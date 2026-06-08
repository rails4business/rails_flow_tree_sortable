class DomainsController < ApplicationController
  layout "flowtree_dashboard"

  before_action :authorize_superadmin
  before_action :set_creator_world, except: [:index]
  before_action :set_domain, only: [:show, :edit, :update, :destroy]

  def index
    @domains = Domain.order(:hostname)
  end

  def show
  end

  def new
    @domain = @creator_world.domains.build
    load_form_data
  end

  def create
    @domain = @creator_world.domains.build(domain_params)

    if @domain.save
      redirect_to creator_world_path(@creator_world), notice: "Dominio creato con successo."
    else
      load_form_data
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    load_form_data
  end

  def update
    if @domain.update(domain_params)
      redirect_to creator_world_path(@creator_world), notice: "Dominio aggiornato con successo."
    else
      load_form_data
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @domain.destroy
    redirect_to creator_world_path(@creator_world), notice: "Dominio eliminato con successo."
  end

  private

  def set_creator_world
    @creator_world = CreatorWorld.find(params[:creator_world_id])
  end

  def set_domain
    @domain = @creator_world.domains.find(params[:id])
  end

  def load_form_data
    @creator_worlds = CreatorWorld.order(:name)
    @nodes = @creator_world.nodes.order(:title)
  end

  def domain_params
    params.require(:domain).permit(
      :hostname, :canonical_host, :locale, :active, :primary,
      :target_controller, :target_action, :creator_world_id, :node_id
    ).tap do |whitelist|
      whitelist[:node_id] = normalize_node_id(whitelist[:node_id])

      if params[:domain][:settings].is_a?(String)
        if params[:domain][:settings].present?
          begin
            whitelist[:settings] = JSON.parse(params[:domain][:settings])
          rescue JSON::ParserError
            @domain.errors.add(:settings, "deve essere un JSON valido") if @domain
            whitelist[:settings] = {}
          end
        else
          whitelist[:settings] = {}
        end
      elsif params[:domain][:settings].is_a?(Hash)
        whitelist[:settings] = params[:domain][:settings].permit!
      end
    end
  end

  def normalize_node_id(value)
    return nil if value.blank?

    value.to_s[/#?(\d+)/, 1]
  end
end

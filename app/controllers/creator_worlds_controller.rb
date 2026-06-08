class CreatorWorldsController < ApplicationController
  layout :creator_world_layout

  before_action :authorize_superadmin, except: [:index, :show, :profile]
  before_action :set_creator_world, only: [:show, :edit, :update, :profile]
  before_action :authorize_profile_access, only: [:profile]

  def index
    @creator_worlds = CreatorWorld.order(:id)
  end

  def show
    @domains = @creator_world.domains.where(active: true).order(primary: :desc, hostname: :asc)
    @public_nodes_count = @creator_world.nodes.published_public.count
    @root_nodes_count = @creator_world.nodes.roots.count
  end

  def profile
    @domains = @creator_world.domains.order(active: :desc, primary: :desc, hostname: :asc)
    @roots = @creator_world.nodes.roots.order(:position, :title)
    @public_nodes_count = @creator_world.nodes.published_public.count
    @root_nodes_count = @roots.size
  end

  def new

    @creator_world = CreatorWorld.new
  end

  def create
    @creator_world = CreatorWorld.new(creator_world_params)

    if @creator_world.save
      redirect_to creator_world_nodes_path(@creator_world), notice: "CreatorWorld creato."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @creator_world.update(creator_world_params)
      redirect_to creator_world_nodes_path(@creator_world), notice: "CreatorWorld aggiornato."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_creator_world
    @creator_world = CreatorWorld.find(params[:id])
  end

  def creator_world_params
    params.require(:creator_world).permit(:name, :slug, :description, :status, :owner_type, :owner_id, :active)
  end

  def authorize_profile_access
    head :forbidden unless can_access_creator_world_management?(@creator_world)
  end

  def creator_world_layout
    return "application" if action_name.in?(%w[index show])

    "flowtree_dashboard"
  end
end

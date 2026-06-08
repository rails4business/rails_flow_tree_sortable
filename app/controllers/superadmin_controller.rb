class SuperadminController < ApplicationController
  layout "flowtree_dashboard"

  before_action :authorize_superadmin

  def index
    @creator_worlds = CreatorWorld.order(:id)
    @total_nodes = Node.count
    @total_contents = NodeContent.count
    @total_domains = Domain.count
    @domains = Domain.order(:hostname).limit(5)
    @sample_creator_world = @creator_worlds.first
    @sample_public_node = Node.published_public.order(:id).first
  end

  def set_override
    session[:override_domain_id] = params[:domain_id].presence
    redirect_back fallback_location: root_path, notice: "Simulazione dominio aggiornata."
  end
end

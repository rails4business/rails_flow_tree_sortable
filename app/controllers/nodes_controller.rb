class NodesController < ApplicationController
  layout :node_layout

  before_action :set_creator_world, if: -> { params[:creator_world_id].present? }
  before_action :authorize_creator_world_access, if: -> { @creator_world.present? }
  before_action :set_scoped_node, only: [:tree, :move, :edit, :update, :destroy]

  def index
    if current_domain&.host == "flowpulse.net"
      @roots = @creator_world.nodes.roots.order(:position, :title)
    elsif current_node.present?
      if current_node.creator_world_id == @creator_world.id
        @roots = [current_node]
      else
        @roots = []
      end
    else
      @roots = @creator_world.nodes.roots.order(:position, :title)
    end

    load_creator_world_profile_context
    render "creator_worlds/profile"
  end

  def show
    @node = visible_nodes_scope.find_by(id: params[:id])
    if @node.blank?
      redirect_hidden_node
      return
    end

    if @node.bridge_node?
      target = @node.resolve_target
      if target != @node && visible_nodes_scope.exists?(id: target.id)
        redirect_to node_path(target), status: :found
      else
        redirect_hidden_node
      end
      return
    end

    @node.build_content if @node.content.blank?
    @children = @node.children.merge(visible_nodes_scope).order(:position, :title)

    
    all_ancestors = @node.self_and_ancestors.reverse
    if current_node.present?
      root_index = all_ancestors.index { |n| n.id == current_node.id }
      @breadcrumbs = root_index ? all_ancestors[root_index..-1] : all_ancestors
    else
      @breadcrumbs = all_ancestors
    end
    visible_breadcrumb_ids = visible_nodes_scope.where(id: @breadcrumbs.map(&:id)).pluck(:id)
    @breadcrumbs = @breadcrumbs.select { |node| visible_breadcrumb_ids.include?(node.id) }

    if current_node.present? && @node.id == current_node.id
      @siblings = [@node]
      @previous_sibling = nil
      @next_sibling = nil
    else
      parent_scope = @node.parent ? @node.parent.children : Node.roots
      @siblings = parent_scope.merge(visible_nodes_scope).order(:position, :title).to_a
      current_index = @siblings.index(@node)
      @previous_sibling = @siblings[current_index - 1] if current_index&.positive?
      @next_sibling = @siblings[current_index + 1] if current_index
    end
    @parent_node = visible_nodes_scope.find_by(id: @node.parent_id) if @node.parent_id.present?
  end

  def tree
    @node.build_content if @node.content.blank?
    if current_node.present?
      @root = current_node
    else
      @root = @node.root
    end
    @tree = @root.hash_tree
    @children = @node.children.order(:position, :title)
    
    all_ancestors = @node.self_and_ancestors.reverse
    if current_node.present?
      root_index = all_ancestors.index { |n| n.id == current_node.id }
      @breadcrumbs = root_index ? all_ancestors[root_index..-1] : all_ancestors
    else
      @breadcrumbs = all_ancestors
    end
    @active_tab = params[:tab].presence_in(%w[node content]) || "node"
  end

  def move
    node = @node
    new_parent_id = params[:parent_id].presence
    new_parent = @creator_world.nodes.merge(visible_nodes_scope).find_by(id: new_parent_id) if new_parent_id
    new_position = move_position(node, new_parent)

    if invalid_parent?(node, new_parent_id, new_parent)
      head :unprocessable_entity
      return
    end

    Node.transaction do
      node.creator_world ||= new_parent&.creator_world
      node.update!(parent: new_parent)
      node.insert_at(new_position)
    end

    head :ok
  end

  def new
    @parent = @creator_world.nodes.merge(visible_nodes_scope).find_by(id: params[:parent_id]) if params[:parent_id].present?
    @node = @creator_world.nodes.new(parent: @parent)
    @node.build_content if @node.content.blank?
    load_creator_worlds
  end

  def create
    @node = @creator_world.nodes.new(node_params.except(:creator_world_id))

    if !valid_parent_for_current_context?(@node.parent_id)
      @node.errors.add(:parent_id, "non è valido o non è accessibile")
      @parent = @node.parent
      load_creator_worlds
      render :new, status: :unprocessable_entity
      return
    end

    if @node.save
      respond_to do |format|
        format.html { redirect_to tree_creator_world_node_path(@creator_world, @node), notice: "Nodo creato." }
        format.turbo_stream do
          @root = @node.root
          @tree = @root.hash_tree
          @children = @node.children.order(:position, :title)
          @active_tab = "node"
          flash.now[:notice] = "Nodo creato."
          render turbo_stream: [
            turbo_stream.replace("tree_sidebar_content", partial: "nodes/tree_view", locals: { tree: @tree, parent_id: @root.parent_id, current_node: @node }),
            turbo_stream.replace("node_workspace", template: "nodes/tree"),
            turbo_stream.replace("flowtree_flash_container", partial: "shared/flowtree_editor/flash")
          ]
        end
      end
    else
      @parent = @node.parent
      load_creator_worlds
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @node.build_content if @node.content.blank?
    load_creator_worlds
  end

  def update
    @node.assign_attributes(node_params.except(:creator_world_id))
    
    if @node.parent_id_changed? && !valid_parent_for_current_context?(@node.parent_id)
      @node.errors.add(:parent_id, "non è valido o non è accessibile")
      load_creator_worlds
      render :edit, status: :unprocessable_entity
      return
    end

    if @node.save
      respond_to do |format|
        format.html { redirect_to tree_creator_world_node_path(@creator_world, @node), notice: "Nodo aggiornato." }
        format.turbo_stream do
          @root = @node.root
          @tree = @root.hash_tree
          @children = @node.children.order(:position, :title)
          @active_tab = "node"
          flash.now[:notice] = "Nodo aggiornato."
          render turbo_stream: [
            turbo_stream.replace("tree_sidebar_content", partial: "nodes/tree_view", locals: { tree: @tree, parent_id: @root.parent_id, current_node: @node }),
            turbo_stream.replace("node_workspace", template: "nodes/tree"),
            turbo_stream.replace("flowtree_flash_container", partial: "shared/flowtree_editor/flash")
          ]
        end
      end
    else
      load_creator_worlds
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    root = @node.root
    is_root = (root == @node)

    @node.destroy!

    respond_to do |format|
      format.html { redirect_to after_destroy_path(root), notice: "Nodo eliminato." }
      format.turbo_stream do
        if is_root
          render html: "<script>window.location.href='#{creator_world_nodes_path(@creator_world)}'</script>".html_safe
        else
          @node = root
          @root = root
          @tree = @root.hash_tree
          @children = @node.children.order(:position, :title)
          @active_tab = "node"
          flash.now[:notice] = "Nodo eliminato."
          render turbo_stream: [
            turbo_stream.replace("tree_sidebar_content", partial: "nodes/tree_view", locals: { tree: @tree, parent_id: @root.parent_id, current_node: @node }),
            turbo_stream.replace("node_workspace", template: "nodes/tree"),
            turbo_stream.replace("flowtree_flash_container", partial: "shared/flowtree_editor/flash")
          ]
        end
      end
    end
  end

  private

  def redirect_hidden_node
    node = Node.find_by(id: params[:id])
    head :not_found and return if node.blank?

    in_scope = if current_domain&.host == "flowpulse.net"
      true
    elsif current_node.present?
      current_node.self_and_descendants.exists?(id: node.id)
    elsif current_domain.present?
      cw = current_domain.respond_to?(:creator_world) ? current_domain.creator_world : nil
      cw.present? && cw.id == node.creator_world_id
    else
      true
    end

    head :not_found and return unless in_scope

    if dedicated_current_domain?
      redirect_to domain_public_fallback_path,
        alert: "Questo nodo non e pubblico. Ti ho riportato all'ingresso del dominio."
      return
    end

    public_parent = nearest_public_parent_for(node)
    if public_parent.present?
      redirect_to node_path(public_parent),
        alert: "Questo nodo non e pubblico. Ti ho portato alla pagina pubblica piu vicina."
    else
      redirect_to creator_worlds_path,
        alert: "Questo nodo non e pubblico. Ti ho portato all'elenco Creator."
    end
  end


  def dedicated_current_domain?
    current_domain.is_a?(Domain) && current_domain.persisted? && current_domain.host != "flowpulse.net"
  end

  def domain_public_fallback_path
    public_domain_target_path ||
      public_domain_node_path ||
      public_domain_creator_world_path ||
      creator_worlds_path
  end

  def public_domain_target_path
    return if current_domain.target_controller.blank? || current_domain.target_action.blank?

    url_for(
      controller: current_domain.target_controller,
      action: current_domain.target_action,
      only_path: true
    )
  rescue ActionController::UrlGenerationError
    nil
  end

  def public_domain_node_path
    return if current_domain.node.blank?
    return unless public_nodes_scope.exists?(id: current_domain.node_id)

    node_path(current_domain.node)
  end

  def public_domain_creator_world_path
    return if current_domain.creator_world.blank?

    creator_world_path(current_domain.creator_world)
  end

  def nearest_public_parent_for(node)
    parent_ids = node.self_and_ancestors.where.not(id: node.id).pluck(:id)
    return if parent_ids.empty?

    public_nodes_scope.where(id: parent_ids).order(depth: :desc, id: :desc).first
  end

  def public_nodes_scope
    base_scope = if current_domain&.host == "flowpulse.net"
      Node.all
    elsif current_node.present?
      current_node.self_and_descendants
    elsif current_domain.present?
      current_domain.creator_world&.nodes || Node.none
    else
      Node.all
    end

    base_scope.published_public
  end

  def set_creator_world
    @creator_world = CreatorWorld.find(params[:creator_world_id])
  end

  def authorize_creator_world_access
    return if can_access_creator_world_management?(@creator_world)

    head :forbidden
  end

  def set_scoped_node
    @node = @creator_world.nodes.merge(visible_nodes_scope).find(params[:id])
  end

  def visible_nodes_scope
    base_scope = if current_domain&.host == "flowpulse.net"
      Node.all
    elsif current_node.present?
      current_node.self_and_descendants
    elsif current_domain.present?
      current_domain.creator_world&.nodes || Node.none
    else
      Node.all
    end

    return base_scope if flow_tree_superadmin?
    return base_scope if @creator_world.present? && can_access_creator_world_management?(@creator_world)

    public_scope = base_scope.published_public
    manageable_world_ids = manageable_creator_world_ids
    return public_scope if manageable_world_ids.empty?

    public_scope.or(base_scope.where(creator_world_id: manageable_world_ids))
  end

  def manageable_creator_world_ids
    owner = current_flow_tree_owner
    return [] if owner.blank?

    CreatorWorld.where(owner_type: owner.class.name, owner_id: owner.id).pluck(:id)
  end

  def valid_parent_for_current_context?(parent_id)
    return true if parent_id.blank?

    if current_node.present?
      visible_nodes_scope.exists?(id: parent_id)
    elsif current_domain.present?
      false
    else
      Node.exists?(id: parent_id)
    end
  end





  def invalid_parent?(node, parent_id, parent)
    return false if parent_id.blank?
    return true if parent.blank?
    return true if node.creator_world_id.present? &&
      parent.creator_world_id.present? &&
      node.creator_world_id != parent.creator_world_id

    node.self_and_descendants.exists?(id: parent_id)
  end

  def move_position(node, parent)
    return params[:position].to_i unless params[:position] == "last"

    scope = parent ? parent.children : Node.roots.where(creator_world_id: node.creator_world_id)
    scope.maximum(:position).to_i + 1
  end

  def load_creator_worlds
    @creator_worlds = CreatorWorld.order(:id)
  end

  def load_creator_world_profile_context
    @domains = @creator_world.domains.order(active: :desc, primary: :desc, hostname: :asc)
    @public_nodes_count = @creator_world.nodes.published_public.count
    @root_nodes_count = @roots.size
  end

  def after_destroy_path(root)
    return creator_world_nodes_path(@creator_world) if root == @node

    tree_creator_world_node_path(@creator_world, root)
  end

  def node_params
    params.require(:node).permit(
      :title,
      :slug,
      :content_type,
      :description,
      :node_type,
      :view_type,
      :status,
      :visibility,
      :parent_id,
      :position,
      :creator_world_id,
      :link_node_id,
      content_attributes: [
        :id,
        :editor,
        :format,
        :body_md,
        :body_html,
        :source_path
      ]
    )
  end


  def node_layout
    return "application" if action_name == "show"
    return "flowtree_editor" if action_name == "tree"

    "flowtree_dashboard"
  end
end

module ApplicationHelper
  def flowtree_dashboard_sections
    world = flowtree_navigation_creator_world
    node = flowtree_navigation_node
    world_pathable = world&.persisted?
    node_pathable = node&.persisted?

    [
      {
        label: "Superadmin",
        role: "superadmin",
        items: [
          flowtree_nav_item("Dashboard", superadmin_dashboard_path, "Diagnostica e mappa ruoli"),
          flowtree_nav_item("Nuovo Creatore", new_creator_world_path, "Crea un CreatorWorld"),
          flowtree_nav_item("Domini", domains_path, "Gestione domini globale")
        ]
      },
      {
        label: "CreatorWorld",
        role: "creator_world",
        items: [
          flowtree_nav_item("Profilo gestione", (profile_creator_world_path(world) if world_pathable), "Dettagli, domini e albero"),
          flowtree_nav_item("Vista nodi", (creator_world_nodes_path(world) if world_pathable), "Nodi del CreatorWorld"),
          flowtree_nav_item("Nuovo nodo", (new_creator_world_node_path(world) if world_pathable), "Crea un root node")
        ]
      },
      {
        label: "Utente",
        role: "public_user",
        items: [
          flowtree_nav_item("Creator", creator_worlds_path, "Elenco pubblico creator"),
          flowtree_nav_item("Portfolio", (creator_world_path(world) if world_pathable), "Show pubblico CreatorWorld"),
          flowtree_nav_item("Nodo pubblico", (flowtree_public_node_path(node) if node_pathable), "Scheda pubblica nodo")
        ]
      }
    ]
  end

  def flowtree_dashboard_current_section
    return "superadmin" if controller_name.in?(%w[superadmin domains])
    return "creator_world" if controller_name == "nodes" && params[:creator_world_id].present?
    return "creator_world" if controller_name == "creator_worlds" && action_name.in?(%w[profile new edit create update])
    return "public_user" if controller_name == "creator_worlds" && action_name.in?(%w[index show])
    return "public_user" if controller_name == "nodes" && action_name == "show"

    "creator_world"
  end

  def flowtree_dashboard_active_role
    role = session[:flowtree_dashboard_role].presence || flowtree_dashboard_current_section
    valid_roles = flowtree_dashboard_sections.map { |section| section[:role] }

    valid_roles.include?(role) ? role : flowtree_dashboard_current_section
  end

  def flowtree_dashboard_roles
    flowtree_dashboard_sections.map do |section|
      first_path = section[:items].find { |item| item[:path].present? }&.dig(:path)
      {
        key: section[:role],
        label: section[:label],
        path: first_path
      }
    end
  end

  def flowtree_dashboard_selected_role_path(role_key)
    role = flowtree_dashboard_roles.find { |item| item[:key] == role_key }
    role&.dig(:path) || request.fullpath
  end

  def flowtree_dashboard_domain_options
    Domain.order(:hostname).map { |domain| [domain.hostname, domain.id] }
  end

  def flowtree_dashboard_active_domain_id
    session[:override_domain_id].presence || current_domain&.id
  end

  def flowtree_public_domain_path(domain)
    flowtree_public_domain_target_path(domain) ||
      flowtree_public_domain_node_path(domain) ||
      flowtree_public_domain_creator_world_path(domain)
  end

  def flowtree_configured_domain_path(domain)
    flowtree_public_domain_target_path(domain) ||
      flowtree_configured_domain_node_path(domain) ||
      flowtree_public_domain_creator_world_path(domain)
  end

  def flowtree_public_node_path(node, *args)
    return nil if node.nil?
    node_path(node.resolve_target, *args)
  end


  def flowtree_dashboard_title
    if defined?(@creator_world) && @creator_world.present?
      @creator_world.display_name
    elsif controller_name == "superadmin"
      "Superadmin"
    elsif controller_name == "domains"
      "Domini"
    else
      "FlowTree"
    end
  end

  def flowtree_dashboard_subtitle
    case controller_name
    when "superadmin"
      "Dashboard tecnica e mappa pagine per ruolo"
    when "domains"
      "Configurazione domini e routing pubblico"
    when "creator_worlds", "nodes"
      "Gestione Creator, nodi e contenuti"
    else
      "Workspace"
    end
  end

  def creator_world_avatar_tag(creator_world)
    image_source = creator_world_avatar_source(creator_world_avatar_owner(creator_world))

    if image_source.present?
      image_tag(
        image_source,
        alt: creator_world.display_name,
        class: "h-5 w-5 rounded-full object-cover ring-1 ring-blue-200"
      )
    else
      content_tag(
        :span,
        creator_world_initials(creator_world),
        class: "inline-flex h-5 w-5 items-center justify-center rounded-full bg-blue-600 text-[10px] font-black leading-none text-white ring-1 ring-blue-200"
      )
    end
  end

  private

  def flowtree_nav_item(label, path, description)
    { label: label, path: path, description: description }
  end

  def flowtree_public_domain_target_path(domain)
    return if domain.target_controller.blank? || domain.target_action.blank?

    url_for(
      controller: domain.target_controller,
      action: domain.target_action,
      only_path: true
    )
  rescue ActionController::UrlGenerationError
    nil
  end

  def flowtree_public_domain_node_path(domain)
    return if domain.node.blank?
    return unless Node.published_public.exists?(id: domain.node_id)

    flowtree_public_node_path(domain.node)
  end

  def flowtree_configured_domain_node_path(domain)
    return if domain.node.blank?

    flowtree_public_node_path(domain.node)
  end


  def flowtree_public_domain_creator_world_path(domain)
    return if domain.creator_world.blank?

    creator_world_path(domain.creator_world)
  end

  def flowtree_navigation_creator_world
    return @creator_world if defined?(@creator_world) && @creator_world&.persisted?
    return @node.creator_world if defined?(@node) && @node&.creator_world&.persisted?
    return @sample_creator_world if defined?(@sample_creator_world) && @sample_creator_world&.persisted?

    CreatorWorld.order(:id).first
  end

  def flowtree_navigation_node
    return @node if defined?(@node) && @node&.persisted?
    return @sample_public_node if defined?(@sample_public_node) && @sample_public_node&.persisted?

    Node.published_public.order(:id).first
  end

  def creator_world_avatar_owner(creator_world)
    return if creator_world.owner_type.blank? || creator_world.owner_id.blank?

    owner_class = creator_world.owner_type.safe_constantize
    return unless owner_class&.<(ActiveRecord::Base)

    creator_world.owner
  rescue NameError, NoMethodError
    nil
  end

  def creator_world_avatar_source(owner)
    return if owner.blank?

    %i[avatar photo image picture profile_image].each do |method_name|
      next unless owner.respond_to?(method_name)

      candidate = owner.public_send(method_name)
      return candidate if candidate.respond_to?(:attached?) && candidate.attached?
      return candidate if candidate.is_a?(String) && candidate.present?
      return candidate.url if candidate.respond_to?(:url) && candidate.url.present?
    end

    %i[avatar_url photo_url image_url picture_url profile_image_url].each do |method_name|
      next unless owner.respond_to?(method_name)

      candidate = owner.public_send(method_name)
      return candidate if candidate.present?
    end

    nil
  end

  def creator_world_initials(creator_world)
    source = creator_world.owner_display_name || creator_world.display_name
    words = source.to_s.scan(/[[:alnum:]]+/).first(2)
    initials = words.map { |word| word.first.upcase }.join

    initials.presence || "C"
  end
end

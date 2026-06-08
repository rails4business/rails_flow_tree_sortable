class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  before_action :set_test_current_context, if: -> { Rails.env.test? }

  helper_method :current_domain, :current_node

  def current_domain
    if defined?(Current) && Current.respond_to?(:domain) && Current.domain.present?
      Current.domain
    elsif session[:override_domain_id].present?
      @_override_domain ||= Domain.find_by(id: session[:override_domain_id])
    else
      @_current_domain_fallback ||= (
        Domain.find_by(hostname: request.host) ||
        Domain.find_by(hostname: "flowpulse.net") ||
        Domain.new(hostname: "flowpulse.net", active: true)
      )
    end
  end


  def current_node
    if defined?(Current) && Current.respond_to?(:node) && Current.node.present?
      Current.node
    else
      current_domain&.node
    end
  end

  private

  def authorize_superadmin
    if respond_to?(:current_user, true)
      user = current_user
      if user.present?
        is_admin = if user.respond_to?(:superadmin?)
                     user.superadmin?
                   elsif user.respond_to?(:superadmin)
                     user.superadmin == true
                   else
                     false
                   end
        head :forbidden unless is_admin
      else
        redirect_to main_app.new_user_session_path rescue head(:unauthorized)
      end
    end
  end

  def flow_tree_superadmin?
    user = current_flow_tree_user
    return false if user.blank?
    return user.superadmin? if user.respond_to?(:superadmin?)
    return user.superadmin == true if user.respond_to?(:superadmin)

    false
  end

  def current_flow_tree_user
    if defined?(Current) && Current.respond_to?(:user) && Current.user.present?
      Current.user
    elsif respond_to?(:current_user, true)
      current_user
    end
  end

  def current_flow_tree_owner
    if defined?(Current) && Current.respond_to?(:profile) && Current.profile.present?
      Current.profile
    elsif respond_to?(:current_profile, true)
      current_profile
    else
      user = current_flow_tree_user
      user.profile if user&.respond_to?(:profile)
    end
  end

  def flow_tree_owner_matches?(creator_world)
    owner = current_flow_tree_owner
    return false if owner.blank?

    owner.class.name == creator_world.owner_type && owner.id == creator_world.owner_id
  end

  def can_manage_creator_world?(creator_world)
    return true if flow_tree_superadmin?

    flow_tree_owner_matches?(creator_world)
  end

  def can_access_creator_world_management?(creator_world)
    return true if creator_world.owner_type.blank? || creator_world.owner_id.blank?

    can_manage_creator_world?(creator_world)
  end

  helper_method :can_manage_creator_world?, :can_access_creator_world_management?, :flow_tree_superadmin?

  def set_test_current_context
    Current.domain = nil
    Current.node = nil
    Current.user = nil
    Current.profile = nil

    if request.headers["X-Test-Domain-Host"].present?
      db_domain = Domain.find_by(hostname: request.headers["X-Test-Domain-Host"])
      Current.domain = db_domain || DummyDomain.new(request.headers["X-Test-Domain-Host"])
    end
    if request.headers["X-Test-Node-Id"].present?
      Current.node = Node.find_by(id: request.headers["X-Test-Node-Id"])
    end
    if request.headers["X-Test-Superadmin"].present?
      Current.user = DummyUser.new(superadmin: request.headers["X-Test-Superadmin"] == "true")
    end
    if request.headers["X-Test-Profile-Id"].present?
      Current.profile = DummyProfile.new(request.headers["X-Test-Profile-Id"].to_i)
    end
  end
end

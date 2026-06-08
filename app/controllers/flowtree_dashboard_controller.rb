class FlowtreeDashboardController < ApplicationController
  VALID_ROLES = %w[superadmin creator_world public_user].freeze

  def set_role
    role = params[:role].to_s
    session[:flowtree_dashboard_role] = role if role.in?(VALID_ROLES)

    redirect_to safe_return_path || request.referer || superadmin_dashboard_path
  end

  def set_domain
    domain_id = params[:domain_id].presence
    domain = Domain.find_by(id: domain_id)
    session[:override_domain_id] = domain ? domain.id.to_s : nil

    redirect_to domain_redirect_path(domain) || safe_return_path || request.referer || superadmin_dashboard_path
  end

  private

  def domain_redirect_path(domain)
    return unless session[:flowtree_dashboard_role] == "public_user"
    return creator_worlds_path if domain.blank?

    helpers.flowtree_public_domain_path(domain) ||
      creator_worlds_path
  end

  def safe_return_path
    return_path = params[:return_to].to_s
    return if return_path.blank?
    return unless return_path.start_with?("/") && !return_path.start_with?("//")

    return_path
  end
end

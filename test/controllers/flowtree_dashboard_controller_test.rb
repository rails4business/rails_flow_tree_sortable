require "test_helper"

class FlowtreeDashboardControllerTest < ActionDispatch::IntegrationTest
  test "sets active dashboard role in session" do
    post flowtree_dashboard_role_url, params: { role: "creator_world" }

    assert_redirected_to superadmin_dashboard_path
    assert_equal "creator_world", session[:flowtree_dashboard_role]
  end

  test "redirects to safe role landing path" do
    post flowtree_dashboard_role_url, params: { role: "public_user", return_to: creator_worlds_path }

    assert_redirected_to creator_worlds_path
    assert_equal "public_user", session[:flowtree_dashboard_role]
  end

  test "sets active dashboard domain override in session" do
    domain = Domain.create!(
      hostname: "dashboard-domain.test",
      creator_world: creator_worlds(:one),
      active: true
    )

    post flowtree_dashboard_domain_url, params: { domain_id: domain.id, return_to: superadmin_dashboard_path }

    assert_redirected_to superadmin_dashboard_path
    assert_equal domain.id.to_s, session[:override_domain_id]
  end

  test "clears dashboard domain override with blank selection" do
    domain = Domain.create!(
      hostname: "clear-dashboard-domain.test",
      creator_world: creator_worlds(:one),
      active: true
    )

    post flowtree_dashboard_domain_url, params: { domain_id: domain.id }
    assert_equal domain.id.to_s, session[:override_domain_id]

    post flowtree_dashboard_domain_url, params: { domain_id: "" }
    assert_nil session[:override_domain_id]
  end

  test "public user selecting domain redirects to target controller action" do
    domain = Domain.create!(
      hostname: "target-dashboard-domain.test",
      creator_world: creator_worlds(:one),
      target_controller: "creator_worlds",
      target_action: "index",
      active: true
    )

    post flowtree_dashboard_role_url, params: { role: "public_user" }
    post flowtree_dashboard_domain_url, params: { domain_id: domain.id, return_to: superadmin_dashboard_path }

    assert_redirected_to creator_worlds_path
    assert_equal domain.id.to_s, session[:override_domain_id]
  end

  test "public user selecting domain redirects to public node when no target exists" do
    node = nodes(:one)
    node.update!(status: "published", visibility: "public")
    domain = Domain.create!(
      hostname: "node-dashboard-domain.test",
      creator_world: creator_worlds(:one),
      node: node,
      active: true
    )

    post flowtree_dashboard_role_url, params: { role: "public_user" }
    post flowtree_dashboard_domain_url, params: { domain_id: domain.id, return_to: superadmin_dashboard_path }

    assert_redirected_to node_path(node)
    assert_equal domain.id.to_s, session[:override_domain_id]
  end

  test "public user selecting domain prefers target over associated public node" do
    node = nodes(:one)
    node.update!(status: "published", visibility: "public")
    domain = Domain.create!(
      hostname: "node-target-dashboard-domain.test",
      creator_world: creator_worlds(:one),
      node: node,
      target_controller: "creator_worlds",
      target_action: "index",
      active: true
    )

    post flowtree_dashboard_role_url, params: { role: "public_user" }
    post flowtree_dashboard_domain_url, params: { domain_id: domain.id, return_to: superadmin_dashboard_path }

    assert_redirected_to creator_worlds_path
    assert_equal domain.id.to_s, session[:override_domain_id]
  end

  test "ignores unknown dashboard role" do
    post flowtree_dashboard_role_url, params: { role: "unknown" }

    assert_redirected_to superadmin_dashboard_path
    assert_nil session[:flowtree_dashboard_role]
  end
end

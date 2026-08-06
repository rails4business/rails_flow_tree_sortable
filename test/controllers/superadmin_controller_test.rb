require "test_helper"

class SuperadminControllerTest < ActionDispatch::IntegrationTest
  setup do
    Node.rebuild!
    @world = creator_worlds(:one)
    @domain = Domain.create!(
      hostname: "simulated-host.com",
      creator_world: @world,
      active: true
    )
  end

  test "standalone fallback: dashboard should be fully accessible when current_user is not defined" do
    # Ensure current_user is not defined
    if ApplicationController.method_defined?(:current_user)
      ApplicationController.send(:remove_method, :current_user)
    end

    get superadmin_dashboard_url(tab: "guide")
    assert_response :success
    assert_select "h1", text: /Superadmin Dashboard/i
    assert_select "h2", text: /Pagine per Ruolo/i
    assert_select "span.badge", text: /Superadmin/i
    assert_select "span.badge", text: /World Creator/i
    assert_select "span.badge", text: /Utente Normale/i
    assert_select "td", text: /Profilo gestione mondo/i
    assert_select "td", text: /Elenco pubblico creator/i
    assert_select "td", text: /Portfolio pubblico mondo/i
    assert_select "a", text: /Vista nodi/i
    assert_select "td", text: /Vista globale nodi/i, count: 0
    assert_select "a", text: /Nodi root/i, count: 0
    assert_select "a", text: /Esplora contenuti/i, count: 0
  end

  test "when current_user is defined and superadmin is true, allows access" do
    ApplicationController.class_eval do
      def current_user
        Struct.new(:superadmin?).new(true)
      end
    end

    get superadmin_dashboard_url
    assert_response :success
  ensure
    ApplicationController.class_eval do
      remove_method :current_user if method_defined?(:current_user)
    end
  end

  test "when current_user is defined and superadmin is false, returns forbidden" do
    ApplicationController.class_eval do
      def current_user
        Struct.new(:superadmin?).new(false)
      end
    end

    get superadmin_dashboard_url
    assert_response :forbidden
  ensure
    ApplicationController.class_eval do
      remove_method :current_user if method_defined?(:current_user)
    end
  end

  test "should set domain override in session and apply it to the dashboard view" do
    post superadmin_set_override_url, params: { domain_id: @domain.id }
    assert_redirected_to root_path
    follow_redirect!

    # Verify that the active domain in diagnostics matches the simulated host
    assert_select ".context-value", text: /simulated-host.com/i
  end

  test "should reset domain override" do
    # Set override
    post superadmin_set_override_url, params: { domain_id: @domain.id }
    follow_redirect!
    assert_select ".context-value", text: /simulated-host.com/i

    # Reset override
    post superadmin_set_override_url, params: { domain_id: "" }
    follow_redirect!
    
    # Active domain should go back to default (flowpulse.net)
    assert_select ".context-value", text: /flowpulse.net/i
  end
end

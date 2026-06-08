ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

class DummyDomain
  attr_accessor :host, :node, :creator_world
  def initialize(host, node = nil)
    @host = host
    @node = node
    @creator_world = node&.creator_world
  end
end

class DummyUser
  attr_reader :superadmin

  def initialize(superadmin: false)
    @superadmin = superadmin
  end

  def superadmin?
    superadmin == true
  end
end

class DummyProfile
  attr_reader :id

  def initialize(id)
    @id = id
  end
end

class Current < ActiveSupport::CurrentAttributes
  attribute :domain, :node, :user, :profile
end

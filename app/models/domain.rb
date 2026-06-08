class Domain < ApplicationRecord
  belongs_to :creator_world
  belongs_to :node, optional: true

  alias_attribute :host, :hostname

  validates :hostname, presence: true, uniqueness: true
  validate :node_belongs_to_same_creator_world

  before_validation :set_defaults

  private

  def set_defaults
    self.settings = {} if settings.blank?
  end

  def node_belongs_to_same_creator_world
    return if node.blank? || creator_world_id.blank?
    return if node.creator_world_id == creator_world_id

    errors.add(:node, "deve appartenere allo stesso CreatorWorld del dominio")
  end
end

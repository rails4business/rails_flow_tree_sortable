class Node < ApplicationRecord
  STATUSES = %w[draft published archived].freeze
  VISIBILITIES = %w[public private member].freeze

  belongs_to :creator_world
  belongs_to :parent, class_name: "Node", optional: true
  has_closure_tree order: "position", dependent: :destroy

  has_one :content,
    class_name: "NodeContent",
    dependent: :destroy,
    inverse_of: :node

  acts_as_list scope: [:parent_id, :creator_world_id]

  accepts_nested_attributes_for :content, update_only: true

  before_validation :set_slug, if: -> { slug.blank? && title.present? }
  before_validation :set_node_defaults
  before_validation :inherit_creator_world_from_parent
  after_initialize :build_default_content, if: :new_record?
  after_save :sync_descendant_creator_worlds, if: :saved_change_to_creator_world_id?

  validates :title, presence: true
  validates :slug, presence: true
  validates :creator_world, presence: true
  validates :node_type, presence: true
  validates :view_type, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :visibility, presence: true, inclusion: { in: VISIBILITIES }
  validate :creator_world_matches_parent

  scope :published_public, -> { where(status: "published", visibility: "public") }

  private

  def set_slug
    self.slug = title.parameterize
  end

  def set_node_defaults
    self.node_type = content_type.presence || "node" if node_type.blank?
    self.view_type = "default" if view_type.blank?
    self.status = "draft" if status.blank?
    self.visibility = "public" if visibility.blank?
  end

  def build_default_content
    build_content if content.blank?
  end

  def inherit_creator_world_from_parent
    self.creator_world ||= parent&.creator_world
  end

  def creator_world_matches_parent
    return if parent.blank?
    return if creator_world_id.blank? || parent.creator_world_id.blank?
    return if creator_world_id == parent.creator_world_id

    errors.add(:parent, "deve appartenere allo stesso CreatorWorld")
  end

  def sync_descendant_creator_worlds
    descendants.update_all(creator_world_id: creator_world_id, updated_at: Time.current)
  end
end

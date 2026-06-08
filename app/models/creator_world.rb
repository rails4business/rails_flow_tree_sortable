class CreatorWorld < ApplicationRecord
  STATUSES = %w[draft published archived].freeze

  belongs_to :owner, polymorphic: true, optional: true

  has_many :nodes, dependent: :restrict_with_error
  has_many :domains, dependent: :destroy

  before_validation :set_slug, if: -> { slug.blank? && name.present? }
  before_validation :set_defaults

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :owner_id, uniqueness: { scope: :owner_type }, if: -> { owner_type.present? && owner_id.present? }

  def display_name
    name.presence || owner_display_name || "CreatorWorld ##{id || "nuovo"}"
  end

  def owner_display_name
    [owner_type, owner_id].compact_blank.join(" #").presence
  end

  private

  def set_slug
    self.slug = name.parameterize
  end

  def set_defaults
    self.status = "draft" if status.blank?
    self.settings = {} if settings.blank?
  end
end

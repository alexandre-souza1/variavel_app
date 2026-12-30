class ActionPlan < ApplicationRecord
  enum :sector, User.sectors, prefix: true
  scope :active, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }
  scope :checklist_tracking_sources, -> { where(checklist_tracking_visible: true) }

  scope :visible_to, ->(user) do
    return all if user.admin?

    left_joins(buckets: { tasks: :task_assignments })
      .where(
        'action_plans."public" = :public OR
         action_plans.user_id = :user_id OR
         action_plans.sector = :sector OR
         tasks.creator_id = :user_id OR
         task_assignments.user_id = :user_id',
        public: true,
        user_id: user.id,
        sector: User.sectors[user.sector]
      )
      .distinct
  end

  belongs_to :user
  has_many :routines, dependent: :restrict_with_error
  has_many :routine_category_buckets, dependent: :destroy
  has_one :gerot_template, class_name: "RoutineTemplate", inverse_of: :action_plan, dependent: :destroy
  has_many :buckets, dependent: :destroy
  has_many :labels, dependent: :destroy
  has_many :meeting_minutes, dependent: :destroy
  has_many :hidden_action_plans, dependent: :destroy

  attr_accessor :bucket_source

  validates :name, presence: true

  before_validation :inherit_user_sector, on: :create

  after_create :create_initial_buckets

  def manageable_by?(user)
    user.present? && (user.admin? || user_id == user.id)
  end

  def archived?
    archived_at.present?
  end

  def archive!
    update!(archived_at: Time.current) unless archived?
  end

  def unarchive!
    update!(archived_at: nil)
  end

  def gerot_year
    routines.order(:created_at, :id).pick(:period_start)&.year || created_at&.year || Date.current.year
  end

  private

  def create_initial_buckets
    names = if bucket_source
      source = bucket_source.buckets.work.reorder(:position, :id)
      ActionPlans::BucketStructure.new(source).canonical.map(&:name)
    else
      ["A Fazer", "Em Andamento", "Concluído"]
    end

    names.each_with_index do |name, position|
      buckets.create!(name: name, position: position)
    end
  end

  def inherit_user_sector
    self.sector ||= user&.sector
  end

end

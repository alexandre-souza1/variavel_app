class User < ApplicationRecord
  COLOR_THEMES = {
    "Blue-Teal" => "blue_teal",
    "Sage-Teal" => "sage_teal",
    "Retro-orange" => "retro_orange",
    "BLACK-MINT" => "black_mint",
    "WHITE-TEA&SAGE" => "white_tea_sage",
    "EARTHY-FOREST-HUES" => "earthy_forest_hues",
    "Halloween" => "halloween"
  }.freeze

  validates :color_theme, inclusion: { in: ->(_user) { COLOR_THEMES.values + ColorTheme.pluck(:key) } }

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  attr_accessor :remove_photo

  has_many :checklists
  has_many :invoices, foreign_key: 'purchaser_id', dependent: :nullify
  has_many :action_plans, dependent: :destroy
  has_one :ai_conversation, dependent: :destroy
  has_many :ai_action_requests, dependent: :destroy
  has_many :ai_api_requests, dependent: :nullify
  has_many :automation_rules, dependent: :restrict_with_error
  has_one :inbox_bucket, -> { where(inbox: true) }, class_name: "Bucket", dependent: :destroy
  has_many :hidden_action_plans, dependent: :destroy
  has_many :task_assignments
  has_many :routine_indicator_assignments, dependent: :destroy
  has_many :tasks, through: :task_assignments
  has_many :stress_test_imports, dependent: :destroy
  has_many :fleet_availabilities, dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :daily_summaries, dependent: :destroy
  has_many :meeting_minute_collaborations, class_name: "MeetingMinute", foreign_key: :collaborator_id, dependent: :nullify
  has_many :meeting_minute_edits, dependent: :restrict_with_exception
  has_many :push_devices, dependent: :destroy
  has_many :sent_notifications,
           class_name: "Notification",
           foreign_key: :actor_id,
           dependent: :nullify

  scope :active, -> { where(active: true) }
  scope :inactive, -> { where(active: false) }

  validates :preferred_ai_model, inclusion: { in: ->(_user) { AiSetting::MODELS.values }, allow_blank: true }
  before_validation :clear_ineligible_ai_model_preference

  def can_choose_ai_model_preference?
    admin? || supervisor?
  end

  before_save :schedule_daily_summary, if: :will_save_change_to_daily_summary_enabled?

  private def schedule_daily_summary
    self.daily_summary_next_run_at = daily_summary_enabled? ? DailySummary.next_delivery : nil
  end

  private def clear_ineligible_ai_model_preference
    self.preferred_ai_model = nil unless can_choose_ai_model_preference?
  end

  def personal_inbox!
    inbox_bucket || with_lock do
      reload_inbox_bucket || create_inbox_bucket!(name: "Entrada", position: -1, inbox: true)
    end
  end

  def retire!
    update!(active: false, retired_at: Date.current)
  end

  def active_for_authentication?
    super && active?
  end

  has_one_attached :photo do |attachable|
    attachable.variant :thumb, resize_to_limit: [150, 150]
  end

  enum :sector, {
    fleet: 0,
    du: 1,
    warehouse: 2,
    hr: 3,
    safety: 4,
    finance: 5,
    planning: 6
  }, prefix: true

  # Mecânicos têm um fluxo próprio e não devem herdar permissões ou
  # redirecionamentos baseados no setor eventualmente gravado no cadastro.
  def sector_fleet?
    !mechanical? && sector == "fleet"
  end

  def sector_du?
    !mechanical? && sector == "du"
  end

  def can_access_az_dashboard?
    !mechanical? && (admin? || supervisor? || sector_warehouse?)
  end

  def can_manage_employees?
    !mechanical? && (admin? || supervisor? || sector_hr?)
  end

  def can_manage_employee_status?(employee)
    return false if mechanical?
    return true if can_manage_employees?
    sector_warehouse? && employee.employee_roles.where(sector: 'az').exists? &&
      !employee.employee_roles.where.not(sector: 'az').exists?
  end

  def employee_sectors
    return %w[du az] if admin?
    return ['du'] if sector_du?
    return ['az'] if sector_warehouse?
    %w[du az]
  end

  def can_manage_time_off?
    !mechanical? && !sector_warehouse? && (admin? || supervisor? || sector_du? || sector_hr? || sector_planning?)
  end

  def can_view_employees?
    !mechanical? && (can_manage_employees? || sector_du? || sector_warehouse? || sector_safety? || sector_planning?)
  end

  def can_view_checklist_tracking?
    can_view_employees? || sector_fleet?
  end

  def can_manage_checklist_tracking_settings?
    admin? || (supervisor? && sector_fleet?)
  end

  def can_view_du_operations?
    !mechanical? && (admin? || supervisor? || sector_du? || sector_fleet? || sector_hr? || sector_safety? || sector_planning?)
  end

  USER_SECTORS = {
    "Frota" => :fleet,
    "DU" => :du,
    "Armazém" => :warehouse,
    "RH" => :hr,
    "Segurança" => :safety,
    "Financeiro" => :finance,
    "Planejamento" => :planning
  }.freeze

  CATEGORY_SECTORS_BY_USER_SECTOR = {
    fleet: ['frota'],
    du: ['rota', 'as'],
    warehouse: ['armazem'],
    hr: ['rh'],
    safety: ['seguranca'],
    finance: ['financeiro'],
    planning: ['gestao']
  }.freeze

  def budget_sectors
    CATEGORY_SECTORS_BY_USER_SECTOR[sector&.to_sym] || []
  end

  def budget_sector
    budget_sectors.first
  end

    enum role: { user: 0, supervisor: 1, admin: 2, mechanical: 3}

  # Defina um valor padrão, se quiser
  after_initialize do
    if self.new_record?
      self.role ||= :user
    end
  end
end

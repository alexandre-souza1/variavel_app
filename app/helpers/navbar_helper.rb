# app/helpers/navbar_helper.rb
module NavbarHelper
  def navbar_home_path
    return root_path unless user_signed_in?

    case current_user.sector
    when "fleet" then dashboard_path
    when "du" then dashboard_mapas_path
    when "warehouse" then dashboard_az_path
    when "finance" then dashboard_invoices_path
    else root_path
    end
  end

  FLEET_LINK_KEYS = %i[fleet_dashboard availability stress_test patio].freeze
  TIRE_ICON = "mdi mdi-tire".freeze
  TIRE_LINKS = [
    { label: "Aferições", path: :tire_schedule_path },
    { label: "Divergências de sulco", path: :tire_inspections_path },
    { label: "Calibragem", path: :tire_pressure_path }
  ].freeze

  FINANCE_LINKS = [
    { label: "Dashboard", path: :dashboard_invoices_path },
    { label: "Lançamentos", path: :invoices_path },
    { label: "Novo Lançamento", path: :new_invoice_path },
    { label: "Centros de Custo", path: :admin_cost_centers_path },
    { label: "Categorias", path: :admin_budget_categories_path },
    { label: "Metas mensais", path: :admin_invoice_goals_path },
    { label: "Fornecedores", path: :suppliers_path }
  ].freeze

  NAVBAR_LINKS = {
    fleet_dashboard: { path: :dashboard_path, icon: "bi-speedometer", label: "Dashboard de Frota", sectors: [:fleet] },
    tires: { path: :tire_schedule_path, icon: TIRE_ICON, label: "Pneus", sectors: [:fleet, :du, :safety] },
    patio: { path: :patio_path, icon: "bi-p-square", label: "Layout do Pátio", sectors: [:fleet, :du, :safety] },
    tasks: {
      path: :action_plans_path,
      icon: 'bi-bar-chart-fill',
      label: 'Tarefas',
      sectors: [:fleet, :warehouse, :hr, :finance, :planning, :du, :safety]
    },
    checklist_tracking: {
      path: :checklist_occurrences_path,
      icon: 'bi-person-exclamation',
      label: 'Acompanhamento de Checklist',
      sectors: [:fleet, :du, :warehouse, :hr, :safety, :planning]
    },
    availability: {
      path: :fleet_availabilities_path,
      icon: 'bi-truck',
      label: 'Disponibilidade',
      sectors: [:fleet, :du]
    },
    gerot: {
      path: :routines_path,
      icon: 'bi-kanban',
      label: 'GEROT',
      sectors: [:fleet, :du, :warehouse, :hr, :finance, :planning, :safety]
    },
    stress_test: {
      path: :placas_por_setor_path,
      icon: 'bi-speedometer2',
      label: 'Stress Test',
      sectors: [:fleet, :safety]
    },
    finance: {
      path: :invoices_path,
      icon: 'bi-coin',
      label: 'Financeiro',
      sectors: [:fleet, :hr, :finance, :planning, :safety]
    },
    du: {
      path: :variaveis_path,
      icon: 'bi-cash-stack',
      label: 'Variáveis',
      sectors: [:du, :hr, :safety]
    }
  }

  REGISTRATION_SUBITEMS = {
    cost_centers: {
      label: 'Centros de Custo',
      path: :admin_cost_centers_path,
      sectors: [:fleet, :finance, :planning, :safety],
      group: 'Finanças'
    },
    budget_categories: {
      label: 'Categorias',
      path: :admin_budget_categories_path,
      sectors: [:fleet, :finance, :planning, :safety],
      group: 'Finanças'
    },
    suppliers: {
      label: 'Fornecedores',
      path: :suppliers_path,
      sectors: [:fleet, :finance, :planning, :safety],
      group: 'Finanças'
    },
    employees: {
      label: 'Colaboradores',
      path: :employees_path,
      sectors: [:du, :warehouse, :hr, :safety, :planning],
      group: 'Geral'
    },
    plates: {
      label: 'Placas',
      path: :plates_path,
      sectors: [:fleet, :du],
      group: 'Geral'
    },
    fleet_availability_email_setting: {
      label: 'E-mail da disponibilidade',
      path: :edit_fleet_availability_email_setting_path,
      sectors: [:fleet],
      group: 'Geral'
    },
    routine_templates: {
      label: 'Modelos de Gerot',
      path: :routine_templates_path,
      sectors: [:fleet, :du, :warehouse, :hr, :finance, :planning, :safety],
      group: 'Geral'
    },
    action_plans: {
      label: 'Planos de Ação',
      path: :action_plans_path,
      sectors: [:fleet, :du, :warehouse, :hr, :finance, :planning, :safety],
      group: 'Geral'
    },
    automations: {
      label: 'Automações',
      path: :automation_rules_path,
      sectors: [:fleet, :du, :warehouse, :hr, :finance, :planning, :safety],
      group: 'Geral'
    }
  }

  # Ordem de exibição dos grupos (caso queira personalizar)
  GROUP_ORDER = ['Finanças', 'DU', 'AZ', 'Geral'].freeze

  # Apenas admin vê tudo; supervisor e usuários comuns seguem as regras do setor
  def can_view_nav_link?(link_key, user)
    return false if user.mechanical?
    return true if user.admin?
    return can_view_fleet_menu?(user) if link_key == :tires
    return user.can_view_checklist_tracking? if link_key == :checklist_tracking
    link = NAVBAR_LINKS[link_key]
    return false unless link
    link[:sectors].include?(user.sector&.to_sym)
  end

  def can_view_fleet_menu?(user)
    FLEET_LINK_KEYS.any? { |key| can_view_nav_link?(key, user) }
  end

  def can_view_subitem?(subitem_key, user)
    return false if user.mechanical?
    return true if user.admin?
    subitem = REGISTRATION_SUBITEMS[subitem_key]
    return false unless subitem
    subitem[:sectors].include?(user.sector&.to_sym)
  end

  def can_view_registration_dropdown?(user)
    return false if user.mechanical?
    return true if user.admin?
    REGISTRATION_SUBITEMS.any? { |key, _| can_view_subitem?(key, user) }
  end

  # Menus DU e AZ: aparecem apenas para admin ou para quem tem o setor correspondente
  def can_view_du_menu?(user)
    return false if user.mechanical?
    return true if user.admin?
    user.sector&.to_sym == :du
  end

  def can_view_az_menu?(user)
    return false if user.mechanical?
    return true if user.admin?
    user.sector&.to_sym == :warehouse
  end
end

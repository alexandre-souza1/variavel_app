class Employee < ApplicationRecord
  CARGO_NIVEL = { 'ajudante' => 0, 'van' => 1, 'motorista' => 2 }.freeze

  has_many :employee_roles, dependent: :restrict_with_exception
  has_many :checklist_occurrences, dependent: :restrict_with_exception
  has_many :employee_career_events, dependent: :restrict_with_exception
  has_many :variable_closings, dependent: :restrict_with_exception
  has_many :drivers, dependent: :restrict_with_exception
  has_many :ajudantes, dependent: :restrict_with_exception
  has_many :operators, dependent: :restrict_with_exception
  has_many :az_ajudantes, dependent: :restrict_with_exception
  has_many :employee_names, dependent: :restrict_with_exception
  has_many :time_off_memberships, dependent: :restrict_with_exception
  validates :nome, presence: true
  validates :matricula, presence: true, unless: :historical_only?
  validates :matricula, uniqueness: true, on: :create, allow_blank: true
  validate :historical_identity
  validate :unique_registration_change, on: :update
  validate :valid_registration_date

  scope :active, -> { where(active: true) }
  scope :visible_to, ->(user) do
    return none unless user&.can_view_employees?
    return all if user.admin? || user.employee_sectors.size == 2

    in_current_or_last_sector(user.employee_sectors)
  end
  scope :for_checklist_tracking, ->(user) do
    user&.sector_fleet? ? all : visible_to(user)
  end
  scope :checklist_participants, -> do
    where.not(id: EmployeeRole.for_directory.where(sector: 'du', cargo: 'ajudante').select(:employee_id))
  end
  scope :archived, -> { where(active: false) }
  before_save do
    self.registration_aliases = (registration_aliases + [matricula_in_database, matricula]).compact.reject(&:blank?).uniq
  end
  after_save { Employees::Registry.synchronize!(self) }

  def self.in_sector(sector, date: Date.current)
    where(id: EmployeeRole.where(sector: sector).on(date).select(:employee_id))
  end

  # Before the first role starts, RH access follows its intended sector.
  # Later transfers only change access on their effective date.
  def self.in_current_or_last_sector(sectors, date: Date.current)
    where(id: EmployeeRole.for_directory(date: date).where(sector: sectors).select(:employee_id))
  end

  def initial_role
    employee_roles.min_by { |role| [role.starts_on || Date.new(1, 1, 1), role.id || 0] }
  end

  def awaiting_function_start?(date: Date.current)
    role = initial_role
    role && (role.pending_start? || (role.starts_on && role.starts_on > date))
  end

  def employment_status_label(date: Date.current)
    return 'Inativo' unless active?
    awaiting_function_start?(date: date) ? 'Em integração' : 'Ativo'
  end

  def reactivatable?(date: Date.current)
    return true unless historical_only?
    return false if matricula.blank?

    role = role_on(date)
    role && (role.du? ? role.promax.present? : role.turno.present?)
  end

  def eligible_for?(feature, date: Date.current)
    return false unless active?
    role = role_on(date)
    return false unless role
    case feature.to_sym
    when :time_off, :pcd then role.du?
    when :consumption then role.du? && %w[motorista van].include?(role.cargo)
    when :az then role.az?
    else false
    end
  end

  def retire!(date: Date.current, user: nil, reason: 'Inativação do cadastro')
    Employees::Registry.retire!(self, date: date, user: user, reason: reason)
  end

  def operational_autonomy
    return false if historical_only? || matricula.blank?
    Employees::Registry.autonomy_record(matricula)&.autonomy || false
  end

  def self.normalized_cpf(value)
    digits = value.to_s.gsub(/\D/, '')
    digits.present? && digits.length <= 11 ? digits.rjust(11, '0') : digits
  end

  def unique_registration_change
    if matricula.present? && will_save_change_to_matricula? && self.class.where(matricula: matricula).where.not(id: id).exists?
      errors.add(:matricula, 'já pertence a outro colaborador; revise os vínculos no RH')
    end
  end

  def historical_identity
    errors.add(:base, 'Cadastro histórico de ex-colaborador deve permanecer inativo.') if historical_only? && active?
  end

  def checklist_identity_label
    [nome, matricula.presence || 'Sem matrícula', historical_only? ? 'Ex-colaborador' : ('Inativo' unless active?)].compact.join(' · ')
  end

  def valid_registration_date
    if registered_on.nil? && registered_on_before_type_cast.present?
      errors.add(:registered_on, 'é inválida')
    elsif registered_on && employee_roles.where('starts_on < ?', registered_on).exists?
      errors.add(:registered_on, 'deve ser igual ou anterior ao início na função')
    end
  end

  scope :with_career_history, -> { where(id: EmployeeRole.select(:employee_id)) }

  def self.duplicate_registration_counts(registrations)
    with_career_history.where(matricula: registrations).where.not(matricula: [nil, ''])
      .group(:matricula).having('COUNT(*) > 1').count
  end

  def linkable_legacy_source?(source)
    resolve_link_pair(source)
    true
  rescue EmployeeRole::HistoryError
    false
  end

  # Returns [destination, source] regardless of which duplicate cadastro the
  # user opened. The RH cadastro wins when one side already has a non-legacy
  # history; two purely legacy records are ordered by cargo progression.
  def resolve_link_pair(other, invert: false)
    raise EmployeeRole::HistoryError, 'Selecione outro cadastro.' if other == self

    cpf_digits = self.class.normalized_cpf(cpf)
    other_cpf_digits = self.class.normalized_cpf(other.cpf)
    raise EmployeeRole::HistoryError, 'Os cadastros devem ter o mesmo CPF para confirmar a identidade.' if cpf_digits.blank? || cpf_digits != other_cpf_digits

    people = [self, other]
    single_legacy = people.select { |person| person.employee_roles.size == 1 && person.employee_roles.first.legacy? }
    established = people.reject { |person| person.employee_roles.size == 1 && person.employee_roles.first.legacy? }

    if established.size == 1 && single_legacy.size == 1
      destination = established.first
      source = single_legacy.first
    elsif people.all? { |person| person.employee_roles.size == 1 && person.employee_roles.first.legacy? }
      if people.all? { |person| person.employee_roles.first.du? }
        ranked = people.sort_by { |person| CARGO_NIVEL.fetch(person.employee_roles.first.cargo, -1) }
        raise EmployeeRole::HistoryError, 'Os cadastros têm o mesmo cargo legado. Informe ao RH qual deles deve permanecer como cadastro principal.' if ranked.first.employee_roles.first.cargo == ranked.last.employee_roles.first.cargo
        destination, source = ranked
      else
        destination, source = people.sort_by(&:id)
      end
    else
      raise EmployeeRole::HistoryError, 'Não foi possível determinar com segurança o cadastro principal e o cadastro legado.'
    end

    destination, source = source, destination if invert

    unless source.employee_roles.size == 1
      raise EmployeeRole::HistoryError, 'O cadastro incorporado precisa ter apenas uma vigência para que o histórico seja mesclado com segurança.'
    end

    [destination, source]
  end

  def role_on(date)
    return unless date
    matches = employee_roles.select { |role| role.covers?(date) }
    raise EmployeeRole::HistoryError, "Vigências sobrepostas para #{nome}." if matches.size > 1
    matches.first
  end

  def maps
    driver_codes = employee_roles.select { |role| role.du? && role.cargo != 'ajudante' }.filter_map { |role| role.promax.presence }.uniq
    helper_codes = employee_roles.select { |role| role.du? && role.cargo == 'ajudante' }.filter_map { |role| role.promax.presence }.uniq
    Mapa.where(matric_motorista: driver_codes).or(Mapa.where(matric_ajudante: helper_codes)).or(Mapa.where(matric_ajudante_2: helper_codes))
  end

  def role_for(mapa)
    role = role_on(mapa.data_formatada)
    return unless role&.du?
    return role if role.matches_map?(mapa)

    # A correção manual existe para mapas legados cuja posição operacional
    # não corresponde ao cargo cadastrado. A pessoa ainda precisa ser dona do
    # código usado no mapa; o override só corrige a regra aplicada naquele mapa.
    role if mapa.cargo_override.present? && mapa.employee_codes.include?(role.promax.to_s)
  end

  def revise_role!(role_id, attributes, user:)
    with_lock do
      self.class.connection.execute("SELECT pg_advisory_xact_lock(739231200)")
      roles = employee_roles.order(Arel.sql('starts_on ASC NULLS FIRST')).to_a
      role = roles.find { |item| item.id == role_id.to_i } || raise(ActiveRecord::RecordNotFound)
      index = roles.index(role)
      previous = index.positive? ? roles[index - 1] : nil
      following = roles[index + 1]
      before = roles.map(&:attributes)
      role.assign_attributes(attributes)
      raise EmployeeRole::HistoryError, 'Informe a data efetiva corrigida.' unless role.starts_on
      role.pending_start = false
      if (previous&.starts_on && role.starts_on <= previous.starts_on) || (following && role.starts_on >= following.starts_on)
        raise EmployeeRole::HistoryError, 'A correção deve manter a ordem das movimentações.'
      end
      # Temporarily save the predecessor boundary without overlap validation;
      # all intervals are validated before this transaction commits.
      previous&.update_columns(ends_on: role.starts_on - 1.day, updated_at: Time.current)
      role.save!
      previous&.validate!
      employee_career_events.create!(user: user, details: { action: 'revise_role', before: before, after: employee_roles.reload.map(&:attributes), reason: role.reason })
    end
  end

  def delete_last_role!(role_id, user:)
    with_lock do
      self.class.connection.execute("SELECT pg_advisory_xact_lock(739231200)")
      role = employee_roles.find(role_id)
      unless user.admin? && role.created_by_id == user.id
        raise EmployeeRole::HistoryError, 'Somente o administrador que registrou a movimentação pode excluí-la.'
      end
      latest = employee_roles.order(Arel.sql('starts_on DESC NULLS LAST')).first
      raise EmployeeRole::HistoryError, 'Exclua primeiro a movimentação mais recente.' unless role == latest
      event = employee_career_events.where("details ->> 'action' = ? AND details -> 'role' ->> 'id' = ?", 'change_role', role.id.to_s).order(:id).last
      previous = event && employee_roles.find_by(id: event.details['previous_role_id'])
      raise EmployeeRole::HistoryError, 'O cargo inicial não pode ser excluído por esta ação.' unless previous
      if employee_career_events.where("details ->> 'action' = ? AND details -> 'original_role' ->> 'cargo' = ?", 'link_record', role.cargo).any? { |link| link.created_at >= role.created_at }
        raise EmployeeRole::HistoryError, 'Esta movimentação envolve vínculo de cadastros. Revise o vínculo antes de excluir.'
      end
      removed = role.attributes
      role.destroy!
      previous.update!(ends_on: event.details['previous_ends_on'])
      employee_career_events.create!(user: user, details: { action: 'delete_role', removed_role: removed, restored_role: previous.attributes })
      Employees::Registry.synchronize!(self)
    end
  end

  def change_role!(attributes, user:)
    with_lock do
      self.class.connection.execute("SELECT pg_advisory_xact_lock(739231200)")
      role = employee_roles.new(attributes.merge(created_by: user))
      raise EmployeeRole::HistoryError, 'Informe a data efetiva da movimentação.' unless role.starts_on
      previous = employee_roles.where.not(id: role.id).order(Arel.sql('starts_on DESC NULLS LAST')).first
      if previous&.pending_start?
        raise EmployeeRole::HistoryError, 'Informe o início na função em Editar dados antes de registrar uma movimentação.'
      end
      role.sector = previous.sector if previous && attributes[:sector].blank? && attributes['sector'].blank?
      if previous && previous.starts_on && role.starts_on <= previous.starts_on
        raise EmployeeRole::HistoryError, 'A movimentação deve ser posterior à última vigência. Corrija o histórico com uma revisão.'
      end
      if previous && EmployeeRole::CARGOS.value?(role.cargo) && !role.follows?(previous)
        allowed = EmployeeRole::PROGRESSAO.fetch(previous.cargo, []).map { |cargo| EmployeeRole::CARGOS.key(cargo) }
        next_cargos = allowed.any? ? allowed.to_sentence : 'nenhum cargo posterior'
        raise EmployeeRole::HistoryError, "#{previous.label} não pode ser alterado para #{role.label}. Próximos cargos permitidos: #{next_cargos}."
      end
      previous_ends_on = previous&.ends_on
      previous&.update!(ends_on: role.starts_on - 1.day)
      role.save!
      employee_career_events.create!(user: user, details: { action: 'change_role', previous_role_id: previous&.id, previous_ends_on: previous_ends_on, role: role.attributes })
      role
    end
  end

  def register_initial_role!(attributes, user:)
    return change_role!(attributes, user: user) if attributes[:starts_on].present? || attributes['starts_on'].present?

    with_lock do
      raise EmployeeRole::HistoryError, 'O cargo inicial já foi cadastrado.' if employee_roles.exists?
      role = employee_roles.create!(attributes.to_h.merge(pending_start: true, created_by: user))
      employee_career_events.create!(user: user, details: { action: 'register_initial_role', role: role.attributes })
      role
    end
  end

  def merge_linked_role!(role_attributes, starts_on:, reason:, user:)
    effective_date = Date.iso8601(starts_on.to_s)
    incoming_cargo = role_attributes['cargo'] || role_attributes[:cargo]
    incoming_promax = role_attributes['promax'] || role_attributes[:promax]
    incoming_legacy = role_attributes['legacy'] || role_attributes[:legacy]
    incoming_sector = role_attributes['sector'] || role_attributes[:sector] || 'du'
    incoming_turno = role_attributes['turno'] || role_attributes[:turno]
    incoming = EmployeeRole.new(cargo: incoming_cargo, promax: incoming_promax, sector: incoming_sector, turno: incoming_turno)
    latest = employee_roles.order(Arel.sql('starts_on DESC NULLS LAST')).first

    if incoming.follows?(latest)
      return change_role!({ cargo: incoming_cargo, sector: incoming_sector, turno: incoming_turno, promax: incoming_promax, starts_on: effective_date,
        reason: reason }, user: user)
    end

    first = employee_roles.order(Arel.sql('starts_on ASC NULLS FIRST')).first
    unless employee_roles.size == 1 && first && first.follows?(incoming)
      raise EmployeeRole::HistoryError, "A posição escolhida não forma uma progressão válida entre #{first&.label || 'os cargos'} e #{EmployeeRole::CARGOS.key(incoming_cargo) || incoming_cargo}."
    end
    raise EmployeeRole::HistoryError, 'A data da progressão deve ser anterior ou igual ao início do cargo principal.' if first.starts_on && effective_date > first.starts_on

    previous_starts_on = role_attributes['starts_on'] || role_attributes[:starts_on]
    previous_starts_on = Date.iso8601(previous_starts_on.to_s) if previous_starts_on.present? && !previous_starts_on.is_a?(Date)
    previous_starts_on ||= effective_date - 1.day if first.starts_on
    raise EmployeeRole::HistoryError, 'A vigência do cargo incorporado deve começar antes da progressão.' if previous_starts_on && previous_starts_on >= effective_date

    with_lock do
      self.class.connection.execute("SELECT pg_advisory_xact_lock(739231200)")
      original_first = first.attributes
      first.update!(starts_on: effective_date)
      inserted = employee_roles.create!(cargo: incoming_cargo, sector: incoming_sector, turno: incoming_turno, promax: incoming_promax,
        starts_on: previous_starts_on, ends_on: effective_date - 1.day,
        legacy: incoming_legacy, reason: reason, created_by: user)
      employee_career_events.create!(user: user, details: {
        action: 'merge_previous_role', role: inserted.attributes,
        adjusted_role: original_first, reason: reason
      })
      inserted
    end
  end

  def merge_variable_closings_from!(source, user:)
    merged = []
    source_closings = source.variable_closings.to_a.group_by { |closing| [closing.sector, closing.year, closing.month] }
      .transform_values { |closings| closings.max_by(&:revision) }

    source_closings.sort_by { |period, _closing| period }.each do |period, closing|
      period = [closing.year, closing.month]
      destination_closing = variable_closings.where(sector: closing.sector, year: period[0], month: period[1]).order(revision: :desc).first
      if destination_closing
        if closing.sector == 'az'
          # Preserve both recorded references. A fresh audited AZ revision is
          # required rather than summing potentially duplicated sources.
          merged << { closing_id: closing.id, destination_closing_id: destination_closing.id,
            year: closing.year, month: closing.month, review_required: true }
          next
        end
        consolidated = VariableClosing.create!(employee: self, user: user, year: period[0], month: period[1],
          revision: variable_closings.where(sector: closing.sector, year: period[0], month: period[1]).maximum(:revision).to_i + 1,
          reason: 'Mesclagem de variáveis de cadastros vinculados',
          result: VariableClosing.merge_results(destination_closing.result, closing.result, employee: self).merge(
            'consolidated_from' => [destination_closing.id, closing.id]
          ))
        merged << { closing_id: closing.id, destination_closing_id: destination_closing.id, consolidated_closing_id: consolidated.id,
                    year: period[0], month: period[1] }
      else
        VariableClosing.where(id: closing.id).update_all(employee_id: id, updated_at: Time.current)
        merged << { closing_id: closing.id, year: period[0], month: period[1], moved: true }
      end
    end
    merged
  end
end

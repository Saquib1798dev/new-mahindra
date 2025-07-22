require 'memoist'
require 'digest/sha1'
require 'memoist'
class User < ActiveRecord::Base
  #extend ActiveSupport::Pizable
  include ExtendedProperties
  include Xmlable

  NUMBER_OF_DIGITS_IN_A_PHONE_NUMBER  = 10
  NUMBER_THREE = 3
  CATEGORY_CODE_CONSIGNMENT_TYPE = "ConsignmentType"
  DISABLE_LOCKED_DUE_TO_MULTIPLE_LOGIN_FAILURES = 'MULTIPLE_LOGIN_FAILURES'
  DISABLE_DISABLED_BY_ADMIN = 'DISABLED_BY_ADMIN'
  # attr_accessor :request_uuid
  #this is commented by developer -saquib 
  audited :except=> [:password,:updater_id,:logged_in_at,:current_user_token,:api_key,:sign_in_count,:last_sign_in_at, :current_sign_in_at, :current_sign_in_ip, :created_at, :updated_at, :last_sign_in_at, :last_sign_in_ip, :logged_in_at, :current_user_token ]
  ###############################
  # apply_simple_captcha                :message => "^Captcha letters did not match"
  # all userstamps refer to this model
  model_stamper
  stampable  # fill in the creator_id, updator_id columns

  include TagConcern
  configure_tag purpose: :lane_classification
  configure_tag purpose: :company_classification
  belongs_to  :company
  belongs_to  :facility
  has_many    :roles
  has_many    :facility_users
  has_many    :facilities,      :through     => :facility_users
  has_many    :task_assignments
  has_many    :group_assignments
  has_many    :consignment_scanning_audits, dependent: :destroy
  has_many    :sent_messages, through: :facilities do
    def outbox
      message_types = proxy_association.owner.privilege_group.try(:message_types).try(:message_types_list)
      where('sent_messages.state = ?', 'created').order('sent_messages.created_at DESC').eager_load([{message_detail: {received_messages: {recipient: :company}}}, :sender]).where('message_details.message_type' => message_types).all
    end
  end
  has_many    :ct_tasks, class_name: "Ct::Task", :as => :trackable,  :dependent => :destroy
  has_many    :events,          :as => :eventable,  :dependent => :destroy
  has_many    :message_details, :as          => :messageable
  has_many    :saved_searches,  :foreign_key => 'creator_id'
  has_many    :saved_reports,   :foreign_key => 'creator_id'
  belongs_to  :privilege_group
  has_many    :subscribed_privileges,  :through => :privilege_group
  has_many    :supplementary_service_orders, through: :facilities
  has_many    :received_messages, through: :facilities do
    def unopened
      message_types = proxy_association.owner.send(:system_privilege?) ? MessageDetail::MESSAGE_TYPES : proxy_association.owner.privilege_group.try(:message_types).try(:message_types_list)
      where('received_messages.state' => 'created').where('message_details.message_type' => message_types).eager_load(:message_detail).count
    end
    def inbox
      message_types = proxy_association.owner.send(:system_privilege?) ? MessageDetail::MESSAGE_TYPES : proxy_association.owner.privilege_group.try(:message_types).try(:message_types_list)
      where('received_messages.state != ?', 'closed').order('received_messages.created_at DESC').eager_load(message_detail: {sent_message: :sender}).where('message_details.message_type' => message_types).all
    end
  end
  has_many :tasks, class_name: "Ct::Task",  :foreign_key => 'creator_id'
  has_many :subscribed_drivers, dependent: :destroy
  has_many :drivers,            through:   :subscribed_drivers
 
  has_many :assigned_user_deps_incidents, class_name: 'DepsIncident', foreign_key: 'assigned_user_id'
  #has_many :closed_by_deps_incidents, class_name: 'DepsIncident',foreign_key: 'closed_by_uid'
  has_many :password_histories
  #this is one association
  belongs_to :primary_user, class_name: "User"
  attr_accessor                 :password, :country_code, :landline_country_code, :is_using_generated_password, :company_destroy
  # attr_accessible               :login, :email, :name, :mobile_number, :facility_id, :facility, :facility_attributes, :password, :password_confirmation,
  #                               :phone_number, :fax_number, :designation, :is_management,:reference_1,:vertical, :landline_number,
  #                               :captcha_key, :captcha, :notify_by_email, :notify_by_sms, :company_id, :privilege_group_id, :logged_in_at, :current_user_token, :last_sign_in_at, :sign_in_count, :current_sign_in_at, :current_sign_in_ip, :last_sign_in_ip,:country_code, :landline_country_code
  accepts_nested_attributes_for :facility
  accepts_nested_attributes_for :facility_users, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['is_subscribed'] == 'false' && attrs['id'].blank? }

  extend_properties_with       :docket_generation_extended_properties, default: { docket_numbers_to_generate: 0, docket_number_generation_trigger_level: 0}, participants: :participants
  # validates_presence_of :facility_id
  # TODO Seems like we have a nested form issue here. This validation fails though facility_id
  # is getting populated
  validates_presence_of       :name, :message => "^Your name should be specified"
#  validates_presence_of       :privilege_group_id, :message => "^Privilege group should be specified"
  validate                    :login_or_email_or_mobile_number_must_be_present, :mobile_number_format
  validates_confirmation_of   :password,                   :if => :password_required?
  validate                    :password_complexity,        :if => :password_required?
  validate                    :password_history_check,     :if => :password_required?
  validate                    :password_min_change_interval, :if => :password_required?
  validate                    :validate_login_in_email, :unless => Proc.new { |u| u.login.blank? && u.email.blank? }
  validates_length_of         :login, :within => 3..40, :unless => Proc.new { |u| u.login.blank? }
  validates_uniqueness_of     :login, :case_sensitive => false, :unless => Proc.new { |u| u.login.blank? }
  validates_uniqueness_of     :email, :case_sensitive => false, :unless => Proc.new { |u| u.email.blank? }, :message => "^User with this email is already registered"
  validates_format_of :email,
                    with: /\A[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\z/i,
                    message: "Email address is not valid",
                    allow_blank: true
  after_validation            :generate_password, :on => :create
  before_update               :encrypt_password
  before_update               :add_passwd_history
  before_validation           :sanitize_mobile_and_email
  before_save                 :upcase_user_name
  before_save                 :truncate_user_name
  before_save                 :add_primary_facility_to_facilities_if_not_present
  before_create               :set_company_id # in a nested form if user is created first, then self.facility is blank, that case is handled in company model.
  before_destroy              :ensure_not_primary_user_of_any_facility
  after_create                :record_create_event
  after_update                :record_update_event
  after_create                :send_user_to_sso
  validates_uniqueness_of     :api_key, :unless => Proc.new { |u| u.api_key.blank? }
  #=============================================#

  scope :ct_operators, ->{ eager_load(:subscribed_privileges).where('subscribed_privileges.privilege_id IN (?)', CompanyPrivilege.ct_operator_privilege_id)}
  scope :ct_account_managers, ->{ eager_load(:subscribed_privileges).where('subscribed_privileges.privilege_id = ?', CompanyPrivilege.ct_account_manager_privilege_id)}
  scope :ct_supervisors, ->{ eager_load(:subscribed_privileges).where('subscribed_privileges.privilege_id IN (?)', CompanyPrivilege.ct_supervisor_privilege_id)}

  def validate_login_in_email
    login_by_email = User.find_by_email(login) if login.present?
    errors.add(:base,"User already present with this login ") if login_by_email.present? && login_by_email != self
    email_by_login = User.find_by_login(email) if email.present?
    errors.add(:base,"User already present with this email ") if email_by_login.present? && email_by_login != self
  end


  def get_appropriate_lanes(lane)
    lanes = employed_by.operational_lanes
    lanes = lanes.where(is_delivery_lane: true) if lane == "Delivery"
    lanes = lanes.where(is_line_haul_lane: true).where(is_feeder_lane: [false,nil]) if lane == "Line Haul"
    lanes = lanes.where(is_pickup_lane: true) if lane == "Pick Up"
    lanes = lanes.where(is_feeder_lane: true ) if lane == "Feeder"
    lanes = lanes.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)) if lane_classification_tags.present?
    lanes = lanes.where('exists (select 1 from coordinates where coordinates.id = coordinate_pairs.origin_coordinate_id AND coordinates.coordinatable_type = ? AND coordinates.coordinatable_id in (?)) OR exists (select 1 from coordinates where coordinate_pairs.is_round_trip =? AND coordinates.id = coordinate_pairs.destination_coordinate_id AND coordinates.coordinatable_type = ? AND coordinates.coordinatable_id in (?))', "Facility", all_my_subscribed_facility_ids, true, "Facility", all_my_subscribed_facility_ids) if ["Line Haul", "Feeder"].include?(lane)
    lanes = lanes.select { |l| can_create_manifest?(l) }
    lanes.compact.uniq.map{|l| [l.name, l.id]}.unshift(['Select Lane', nil])
  end

  # def get_appropriate_lanes(lane) #Current once look much better than this so we didn't use this login by senthil
  #   lanes = employed_by.operational_lanes.joins(:origin_coordinate, :destination_coordinate)
  #   lanes = lanes.where(is_delivery_lane: true) if lane == "Delivery"
  #   lanes = lanes.where(is_line_haul_lane: true).where(is_feeder_lane: [false,nil]) if lane == "Line Haul"
  #   lanes = lanes.where(is_pickup_lane: true) if lane == "Pick Up"
  #   lanes = lanes.where(is_feeder_lane: true ) if lane == "Feeder"
  #   lanes = lanes.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)) if lane_classification_tags.present?
  #   lanes = lanes.where("(coordinates.coordinatable_type = ? AND coordinates.coordinatable_id in (?)) OR (coordinate_pairs.is_round_trip =? AND destination_coordinates_coordinate_pairs.coordinatable_type = ? AND destination_coordinates_coordinate_pairs.coordinatable_id in (?))", "Facility", all_my_subscribed_facility_ids, true, "Facility", all_my_subscribed_facility_ids) if ["Line Haul", "Feeder"].include?(lane)
  #   unless has_privilege?(:plan_across_facilities)
  #     if lane == "Pick Up"
  #       lanes = lanes.where("(coordinates.coordinatable_type = ? AND coordinates.coordinatable_id in (?)) OR (coordinates.coordinatable_type <> ? AND destination_coordinates_coordinate_pairs.coordinatable_type = ? AND destination_coordinates_coordinate_pairs.coordinatable_id in (?))", "Facility", all_my_subscribed_facility_ids, "Facility", "Facility", all_my_subscribed_facility_ids)
  #     else
  #       lanes = lanes.where("(coordinates.coordinatable_type = ? AND coordinates.coordinatable_id in (?))", "Facility", all_my_subscribed_facility_ids)
  #     end
  #   end
  #   lanes.select('coordinate_pairs.id, coordinate_pairs.name').map{|l| [l.name, l.id]}.unshift(['Select Lane', nil])
  # end

  def attached_vehicles
    AttachedVehicle.where(facility_id: subscribed_facility_ids)
  end

  def leased_vehicles
    attached_vehicles.where(service_receiver_id: company_id)
  end

  def provided_vehicles
    attached_vehicles.where(service_provider_id: company_id)
  end

  def mobile_label_printer_code
    facility&.default_printer_code("mobile_label")
  end

  def linked_users
    return @linked_users if @linked_users.present?
    @linked_users = primary_user_id.blank? ? User.where(primary_user_id: id) : User.where("(id = ? OR primary_user_id = ?) AND id != ?", primary_user_id, primary_user_id, id)
  end

  def user_linked?
    primary_user_id.present? || User.where(primary_user_id: id).present?
  end

  def user_link_supported?
    company.present? && company.company_association.present?
  end

  def associated_companies
    (company.present? && company.associated_companies.presence) || primary_user.try(:associated_companies)
  end

  def create_linked_user(linked_user)
    User.shipx_transaction do
      linked_user.save!
      self.updating_new_linked_user(linked_user)
      self.update_attributes!(email: linked_user.email) if self.email.blank? && linked_user.email.present?
    end
  end

  def update_linked_users(user_ids, is_new_linked_user=false)
    User.transaction do
      current_ids = self.linked_users.map(&:id)
      removable_ids = current_ids - user_ids
      addable_ids = user_ids - current_ids
      User.where(id: removable_ids).joins(:company).where(companies: {company_association_id: self.company.try(:company_association_id)}).update_all(primary_user_id: nil) if removable_ids.present? && !is_new_linked_user
      User.where(id: addable_ids).joins(:company).where(companies: {company_association_id: self.company.try(:company_association_id)}).
          where('companies.id not in (?)', self.linked_users.pluck('company_id').presence || '').update_all(primary_user_id: self.id) if addable_ids.present?
      true
    end
  end

  def updating_new_linked_user(user)
    raise ShipxException.new("User of #{user.company.name} is already linked" ,self) if self.linked_users.map(&:company_id).include?(user.try(:company_id))
    self.update_linked_users([user.try(:id)],true)
  end

  def time_zone
    company.time_zone
  end

  def can_create_trip?(l)
    return false unless l.present?
    return true if has_privilege?(:plan_across_facilities)
    match_with = l.origin_facility_id.presence || l.all_points.compact.first
    match_with.present? && all_my_subscribed_facility_ids.include?(match_with)
  end

  def default_pickup_branch(ln)
    return primary_facility if ln.blank? || ln&.origin_facility.blank?
    fac = ln&.service_provider&.facilities&.detect{|f| f&.id == ln&.origin_facility&.id && f&.is_ship_from_address? } if ln&.origin_facility&.present?
    fac.presence || primary_facility
  end
  
  def has_access?(obj)
    case
    when obj.is_a?(TransportOrder)
      outsourced_lr_service_provider_id = obj.outsourced_lr_service_provider_id if obj.is_a?(Lr) && obj.outsourced?
      [obj.shipper_id, obj.service_provider_id, outsourced_lr_service_provider_id].include?(employed_by.id)
    when obj.is_a?(ConsignmentInvoice) || obj.is_a?(LrContent)
      outsourced_lr_service_provider_id = obj.lr.outsourced_lr_service_provider_id if obj.lr.outsourced?
      [obj.shipper_id, obj.lr.service_provider_id, outsourced_lr_service_provider_id].include?(employed_by.id) 
    when obj.is_a?(Response)
      [obj.service_provider_id, obj.request&.requester_id].include?(employed_by.id)
    when obj.is_a?(Invoice)
      [obj.vendor_id, obj.customer_id].include?(employed_by.id) || obj.has_lr_outsourced_to?(employed_by.id)
    when obj.is_a?(Ledger)
      return true if obj.company_id == employed_by.id
    when obj.is_a?(DepsIncident)
      return true
      case
      when obj.ledgerable.is_a?(Facility)
        facilities.include?(obj.ledgerable.id)
      when obj.ledgerable.is_a?(Company)
        employed_by.id == obj.ledgerable.id
      when obj.ledgerable.is_a?(Driver)
        # Not sure if we have driver view for ledger but adding it for now.
        driver_ids.include?(charge.ledgerable.id)
      else
        #Should never come here unless we add more ledgerable type
        return false
      end
    when obj.is_a?(SupplementaryServiceOrder)
      return true if obj.company_id == employed_by_id && search_across_facilities?
      return true if obj.customer_facility_id.present? && subscribed_facility_ids.include?(obj.customer_facility_id)
      return true if subscribed_facility_ids.include?(obj.facility_id)  ## Only shown for shipx customer.
      return true if obj.provided_for.present? && has_access?(obj.provided_for) #Currently it can be called for 
      #if company on SO is same as vendor or customer, then the previous 2 conditions will take care of access to this SO, following is only for vendor or customer on SO
      return true if [obj.customer_id, obj.service_provider_id].include?(employed_by.id) && obj.company_id != employed_by_id        
      false
    when obj.is_a?(Request)
      can_access_request?(obj)
    when obj.is_a?(Vehicle)
      [obj&.owned_by_company_id,obj&.managed_by_company_id].include?(employed_by.id)
    when obj.is_a?(ReconcileDetail)
      [obj.customer_id, obj.vendor_id].include?(employed_by.id)
    when obj.is_a?(CategoryCode)
      obj.company_id == company_id && is_management?
    when obj.is_a?(Company)
      obj.shipx_customers.detect{|sc| sc.id == company_id}.present?
    when obj.is_a?(Contract)
      [obj.customer_id, obj.vendor_id].include?(employed_by.id)
    else
      #Should never come here unless we add more obj type
      return false
    end
  end

  def role_symbols2
    syms = (roles || []).map{|r| r.title.to_sym}
    if syms.empty?
      # Code for backwards compatibility till we move completely to role based auth.
      base_role = employed_by.class.to_s
      syms.push((base_role + "_user").to_sym) # Shipper_user, Transtech_user, ServiceProvider_user ...
      if is_management
        syms.push((base_role + "_admin").to_sym) # Shipper_admin, Transtech_admin, ServiceProvider_admin ...
      end
    end
    syms
  end

  # New role symbols which will have privilege information attached
  def role_symbols
    user_roles         = roles.present? ? roles.map { |r| r.title.to_sym } : ['user', 'admin']
#    privilege_records  = SubscribedCompanyPrivilege.find(:all, :conditions => ["company_id = ?", employed_by_id], :include => :company_privilege)
#    privileges         = privilege_records.map   { |p| p.name }.push('misc')
    #privileges  = privileges.present? ? privileges : employed_by.class.to_s.underscore
    privileges         = user_privilege_symbols.push('misc')
    #normal user can view or add or edit the task types and groups
    privileges         = privileges.push('task_types_groups')
    base_privilege = employed_by.class.to_s.underscore
    symbols     = [base_privilege.to_sym]
    privileges.each do |privilege|
      symbols.push("#{base_privilege}_user_#{privilege}".to_sym)
      if is_management
        symbols.push("#{base_privilege}_admin_#{privilege}".to_sym)
      end
    end
    symbols
  end

  def is_driver
    subscribed_drivers.present?
  end

  def split_shipper_facility_for_request_creation?
    Rails.application.config.split_shipper_facility_for_request_creation
  end

  def primary_facility
    facility
  end

  def self.find_by_login_or_email(login_or_email)
    where("login = ? OR email = ?", login_or_email, login_or_email).first
  end

  # Authenticates a user by their login name and unencrypted password.  Returns the user or nil.
  def self.authenticate(login_or_email, password)
    u = find_by_login_or_email(login_or_email)
    retrn = u && u.authenticated?(password) ? u : nil
    u.is_using_generated_password = u.is_generated_password?(password) if u.present?
    retrn
  end

  # Encrypts some data with the salt.
  def self.encrypt(password, salt)
    Digest::SHA1.hexdigest("--#{salt}--#{password}--")
  end

  # Encrypts the password with the user salt
  def encrypt(password)
    self.class.encrypt(password, salt)
  end

  def authenticated?(password)
    crypted_password == encrypt(password) || generated_crypted_password == encrypt(password)
  end

  def remember_token?
    remember_token_expires_at && Time.current < remember_token_expires_at
  end

  # These create and unset the fields required for remembering users between browser closes
  def remember_me
    remember_me_for 2.weeks
  end

  def remember_me_for(time)
    remember_me_until time.from_now
  end

  def remember_me_until(time)
    self.remember_token_expires_at = time
    self.remember_token            = encrypt("#{email}--#{remember_token_expires_at}")
    save(validate: false)
  end

  def email
    read_attribute(:email).presence || primary_user.try(:email)
  end

  def forget_me
    self.remember_token_expires_at = nil
    self.remember_token            = nil
    save(validate: false)
  end

  # Returns true if the user has just been activated.
  def recently_activated?
    @activated
  end

  # reset the password to a new generated password. The new password will
  # be available in 'password' attribute
  # also used as after filter
  def generate_password
    if password_validator.present?
      self.password = password_validator.generate_password
      self.salt = Digest::SHA1.hexdigest("--#{Time.current.to_s}--#{login}--") if new_record? || salt.nil?
      self.generated_crypted_password = encrypt(password)
      self.generated_password_date = DateTime.now
      self.is_using_generated_password = true
    end
  end

  def is_generated_password?(pass = password)
    self.generated_crypted_password == encrypt(pass)
  end

  def is_password_expired?
    if is_using_generated_password
      return true if password_validator.present? && password_validator.for_single_use?
      return true if generated_password_date.present? && password_expiration_interval.present? && generated_password_date < (Date.today - password_expiration_interval)
    end
    return true if password_expire_date.present? && password_expire_date.to_date < Date.today
    false
  end

  def truncate_login(login)
    return login if login.blank? || login.size < 40
    login[0..39]
  end

  def generate_login
    login_schemes = []

    # first option: first-name
    login_schemes << Proc.new { |user| (self.first_name) }

    if self.last_name.present?
      # second option: last-name
      login_schemes << Proc.new { |user| (self.last_name) }

      # third option: first-name + first-letter-of-last-name
      login_schemes << Proc.new { |user| (self.first_name + self.last_name[0,1]) }

      # fourth option: first-letter-of-first-name + last-name
      login_schemes << Proc.new { |user| (self.first_name[0,1] + self.last_name) }

      # fifth option: first-letter-of-last-name + first-name
      login_schemes << Proc.new { |user| (self.last_name[0,1] + self.first_name) }

      # sixth option: last-name + first-letter-of-first-name
      login_schemes << Proc.new { |user| (self.last_name + self.first_name[0,1]) }

      # seventh option: last-name + company-name
      login_schemes << Proc.new { |user| (self.last_name + "_" + self.employed_by.name.split(/\s+/).join("_")) }
    end

    # eighth option: firstname + company-name
    login_schemes << Proc.new { |user| (self.first_name.to_s + "_" + self.employed_by.name.split(/\s+/).join("_")) }

    index = rand(login_schemes.size)
    login_schemes.size.times do
      login = login_schemes[index].call(self).to_s.downcase[0,40]
      if login.size > NUMBER_THREE && User.where(:login => login).count == 0 && User.where(:email => login).count == 0
        # found one unique login
        self.login = login
        return login
      end
      index = (index + 1) % login_schemes.size
    end
    self.login = truncate_login(self.first_name + "_" + self.employed_by.name.split(/\s+/).join("_") + "_" +rand(10000..99999).to_s)
  end

  def unsuccessful_login
    update_attribute(:unsuccessful_login_attempts, (unsuccessful_login_attempts + 1))
  end

  def reset_login_attempts
    update_attribute(:unsuccessful_login_attempts, 0)
  end

  def is_tt?
    self.employed_by.is_a? Transtech
  end

  def employed_by
    # Rails.application.reloader.reload!
    # Rails.application.eager_load!
    @employed_by ||= Company.find_by_id(employed_by_id)
  end

  def employed_by_id
    @employed_by_id ||= (self.company_id || self.try(:facility).try(:company_id))
  end

  def admin?
    self.is_management
  end

  def self.shipx_admin
    #self.find_by_login('shipx_admin')
    @shipx_admin ||= User.where(company_id: 1).where('login like ?', '%admin%').first ||
                       User.where(company_id: 1).first
  end

  # for pagination
  def self.per_page
    5
  end

  def send_reset_password_by_email_and_sms
    generate_password
    return false unless save
    email_subject = "Your shipX password has been reset"
    send_email(email_template, email_subject, reset_password_xml, [self.company.id, shipx_customer.id]) if email.present?
    send_message(email_template, reset_password_xml, [self&.company&.id, shipx_customer&.id]) if mobile_number.present?
  end

  def send_email(email_template_base_name, email_subject, xml=nil, template_priority_order = [] , reference =nil, template_date = Date.current)
    template = TemplateHelper.template(EMAIL, email_template_base_name, template_priority_order, reference, template_date)
    @content = ShipX::Xslt.new(template).apply_to(xml) if template.present? && xml.present?
    if SidekiqWorker.is_worker_active?(PasswordResetMailerWorker)
      Rails.logger.info("User---send_mail---PasswordResetMailerWorker---")
      PasswordResetMailerWorker.perform_async(self.id, email_subject, @content)
    else
      Rails.logger.info("User---send_mail---DelayedJob---")
      NotificationMailer.delay.password_reset(self, email_subject, @content)
    end
  end

  def send_message(template_base_name, xml=nil, template_priority_order = [] , reference =nil, template_date = Date.current)
    template, content_id = TemplateHelper.sms_template_with_content_id(template_base_name, template_priority_order, shipx_customer.try(:id), reference, template_date)
    sms_content = ShipX::Xslt.new(template).apply_to(xml) if template.present?
    if mobile_number.present?
    if SidekiqWorker.is_worker_active?(SendUserSmsWorker)
        Rails.logger.info("User---send_message---SendUserSmsWorker---")
        SendUserSmsWorker.perform_async(
          self.id,
          sms_content,
          mobile_number,
          false,
          nil,
          self.shipx_customer.try(:id),
          content_id
        )
      else
        Rails.logger.info("User---send_message---DelayedJob---")
        self.send_later(:send_sms, sms_content, mobile_number, false, nil, self.shipx_customer.try(:id), content_id)
      end
    end
  end

  def send_reset_password_by_email
    generate_password
    return false unless save
    email_subject = "Your shipX password has been reset"
    send_email(email_template, email_subject, reset_password_xml,[self&.company&.id, shipx_customer&.id]) if email.present?
  end

  def country_code_for(mobile)
    mobile.present? && TranstechHelper.get_country_code(mobile) || default_country_code
  end

  def default_country_code(user=nil)
    country_code.presence || landline_country_code.presence ||
      TranstechHelper.get_country_code(mobile_number).presence ||
      TranstechHelper.get_country_code(landline_number).presence ||
      country_code_from_facility.presence ||
      user.try(:default_country_code)
  end

  def country_code_from_facility
    facility.try(:country_code)
  end

  def send_reset_password_by_sms
    generate_password
    return false unless save
    send_message(email_template, reset_password_xml, [self&.company&.id, shipx_customer&.id])
  end

  def can_user_manage_attachment?(attachment)
   is_tt? ? true : has_privilege?(:can_manage_attachment)
  end

  def send_sms(message, mobile_number, mail_on_fail=false, sender_id=nil, company_id=nil, content_id=nil)
    SMSNotifier.deliver_sms(message, mobile_number, mail_on_fail, sender_id, company_id, content_id)
  end

  def get_checklists_for(type,current_user)
    check_list_headers = CheckListHeader.where(cl_type: type,status: "Active").valid_for_start_date(Date.today).order('start_date')
    return [] if check_list_headers.blank?
    check_list_headers.joins(:facility_checklists).where("facility_checklists.facility_id = ?", current_user.facility_id).presence || check_list_headers.where(company_id: current_user.company_id, is_default: true).presence || check_list_headers
  end

  def suspended_or_rejected?
    #commented this code for this 
    #calling of method 
    #this was commented 
    !employed_by.is_a?(Transtech) ? (employed_by.reload.suspended? || employed_by.reload.rejected?) : false
  end

  # No primary facility check
  def dashboard_procurement_requests(page)
    Quote.where(:status => Request::DASHBOARD_STATUS_ARRAY).
          where('requestable_id IS NOT NULL').
          where("exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = requests.id and company_id = ? and (permission_bits & ?) )",
                         Request.to_s, employed_by_id, MANAGE).
          order(:id).
          includes([{:quote_service_provider_responses => [:service_provider, :permissions]}, :events, :permissions]).
          paginate(:page => page)
  end

  def find_procurement_request(req_id)
    find_request(req_id)
  end

  def requested_proposal_request_headers(page=1)
    ProposalRequestHeader.
      where(requester_id: employed_by_id).
      where(closed: false).
      order("due_at DESC").
      paginate(page: page)
  end

  def received_proposal_request_headers(page=1)
    ProposalRequestHeader.
      joins(:proposal_requests => :proposal_responses).
      where(closed: false).
      where("requests.proposal_request_header_id is not null").
      where("responses.service_provider_id" => employed_by_id).
      where("responses.status" => [:initialized, :responded]).
      order("due_at DESC").uniq.
      paginate(page: page)
  end

  def dashboard_initiated_proposal_requests(page, is_booked=false)
    if self.facility.is_primary
      conditions = "exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = requests.id and company_id = ? and (permission_bits & ? = ?) ) AND ("
      params = [Request.to_s, employed_by_id, MANAGE, MANAGE ]
      conditions << "is_booked = ? "
      params.push is_booked
      if (is_booked) then
        conditions << "OR (is_booked = ? and exists (select '1' from responses where request_id = requests.id and is_booked = ?))"
        params.push(false,true)
      end

      conditions << ") AND status in (#{Request::DASHBOARD_STATUSES})"

      ProposalRequest.where(conditions, *params).order(:id).paginate(:page => page)
    else
      conditions = "( is_booked = ? "
      params = [ is_booked ]
      if (is_booked)
        conditions << "OR (is_booked = ? and exists (select '1' from responses where request_id = requests.id and is_booked = ?))"
        params.push(false,true)
      end
      conditions << ") AND status in (#{Request::DASHBOARD_STATUSES})"

      conditions << " AND exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = requests.id and company_id = ? and facility_id in (?) and (permission_bits & ? = ?) )"
      params.push Request.to_s , employed_by_id , facility_ids , MANAGE , MANAGE

      ProposalRequest.where(conditions, *params).order(:id).paginate(:page => page)
    end
  end

  def dashboard_respondable_proposal_requests(page, is_booked=false)
      additional_condition_when_response_booked_but_contracts_not_created = "( is_booked = true and not exists  (select '1' from contracts where request_id = responses.request_id and vendor_id = responses.service_provider_id) )"

      if self.facility.is_primary
        condition_params = []
        condition_str = "exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = responses.id and company_id = ? and permission_bits & ? =  ? ) AND status in (#{Response::DASHBOARD_STATUSES}) "
        condition_params.push(Response.to_s, employed_by_id, READ_WRITE, READ_WRITE)
        condition_str << " and ( is_booked = ? "
        condition_params.push(is_booked)
        if (!is_booked) then
          condition_str << " or "
          condition_str << additional_condition_when_response_booked_but_contracts_not_created
        end
        condition_str << ")"
        dashboard_responses = ProposalResponse.where(condition_str, *condition_params).
                                               order('id').
                                               includes(:request).
                                               paginate(:page => page).all
      else
        condition_params = []
        condition_str = "exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = responses.id and company_id = ? and facility_id in (?) and permission_bits & ?)  AND status in (#{ProposalResponse::DASHBOARD_STATUSES})"
        condition_params.push(Response.to_s, employed_by_id, facility_ids, READ_WRITE)
        condition_str << " and ( is_booked = ? "
        condition_params.push(is_booked)
        if (!is_booked) then
          condition_str << " or "
          condition_str << additional_condition_when_response_booked_but_contracts_not_created
        end
        condition_str << ")"
        dashboard_responses = ProposalResponse.where(condition_str, *condition_params).
                                               order('id').
                                               includes([{:request => [:permissions]}, :permissions]).
                                               paginate(:page => page).all
      end

      dashboard_responses.reject!{ |res| res.request.has_permission?(employed_by.id, Request::ANY_FACILITY, MANAGE) } #Remove responses for requests initiated/managed by your own company.


      dashboard_responses = dashboard_responses.sort_by(&:status)
      requests = dashboard_responses.collect { |dashboard_response| dashboard_response.request}.uniq
      dashboard_requests = requests.select { |request| !(request.is_booked? || request.is_closed_or_canceled?) } # all the open quotes
      rejected_requests  = requests.select { |request| (request.is_booked? &&
                          request.booked_with_service_provider_ids.find{ |id| (id == employed_by.id) }.nil?) || request.is_closed?}


      [dashboard_requests.uniq, rejected_requests.uniq, dashboard_responses]
  end

  def dashboard_quotes(page)
    if employed_by.is_a?(Shipper)
      employed_by.dashboard_quotes(page, facility_ids_for_dashboard)
    elsif employed_by.is_a?(ServiceProvider)
      service_provider_dashboard_quotes(page).first
    end
  end

  def service_provider_dashboard_quotes(page, is_booked=false)
    return unless employed_by.is_a?(ServiceProvider)
    responses = QuoteServiceProviderResponse.where(is_booked: is_booked, is_response_for_self_request: false, service_provider_id: company_id, status: Response::ACTIVE_STATUSES)
    responses = responses.where('ready_for_pickup_at > ?', 2.months.ago)
    responses = responses.where(serving_facility_id: subscribed_facility_ids) unless has_privilege?(:search_consignment_across_facilities)
    responses = responses.eager_load(:request).where("requests.is_booked = ? AND requests.status in (?)", is_booked, Quote::DASHBOARD_STATUS_ARRAY)
    responses = responses.order('request_id DESC').paginate(:page => page)
    [responses.map(&:quote), responses]
  end

  def service_provider_booked_quotes(page)
    return unless employed_by.is_a?(ServiceProvider)
    responses = QuoteServiceProviderResponse.where(is_booked: true, is_response_for_self_request: false, service_provider_id: company_id, status: Response::ACTIVE_STATUSES << "refined")
    responses = responses.where(serving_facility_id: facility_ids) unless has_privilege?(:search_consignment_across_facilities)
    responses = responses.eager_load(:request).where("requests.is_booked = ? AND requests.status in (?)", true, [Quote::PROCESSING, Quote::PROCESSED, Quote::CLOSED])
    responses = responses.order('request_id DESC').paginate(:page => page)
    [responses.map(&:quote), responses]
  end

  def rejected_quotes(page)
    if employed_by.is_a?(ServiceProvider)
      #employed_by.service_provider_dashboard_quotes.second
      # booking_dashboard_quotes.second
      service_provider_dashboard_quotes(page).second
    end
  end

  def booking_dashboard_quotes(page)
    if employed_by.is_a?(Shipper)
      employed_by.booking_dashboard_quotes(page, facility_ids_for_dashboard)
    elsif employed_by.is_a?(ServiceProvider)
      service_provider_booking_dashboard_quotes(page).first
    end
  end

  def find_booking_dashboard_quote(req_id)
    q = find_quote(req_id)
    return q.present? && q.is_booked? ? q : nil
  end

  def service_provider_booking_dashboard_quotes(page)
    if employed_by.is_a?(ServiceProvider)
      employed_by.service_provider_booking_dashboard_quotes(page, facility_ids_for_dashboard)
    end
  end

  def find_quote(req_id)
    request = find_request(req_id)
    request.is_a?(Quote) ? request : nil
  end

  def find_request(req_id)
    request = Request.find_by_id(req_id)
    return can_access_request?(request) ? request : nil
  end

  def find_market_vehicle_auth(mva_id)
    mva = MarketVehicleAuth.find_by_id(mva_id)
    return can_access_request?(mva.request) ? mva : nil
  end

  def can_access_request?(request)
    return false unless request
    return true if is_tt?
    return true if request.is_user_permitted?(self)

    return true
    # return request.has_permission?(employed_by.id) &&
    #        request.responses.where("exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = responses.id and company_id = ? and facility_id in (?) and (permission_bits & ?))",
    #           Response.to_s, employed_by.id , self.facility_ids, READ_WRITE).present?
  end

  def find_product(prod_id)
    product = Product.find(prod_id)
    if product.present?
      product.shipper_id == employed_by_id || employed_by.relationship_company?(product.shipper_id) ? product : nil
    else
      nil
    end
  end

  def find_inventory(inv_id)
    inventory = Inventory.find_by_id(inv_id)
    inventory && inventory.visible_to(self) ? inventory : nil
  end

  # Method signature is a bit confusing, currently, we are not using type for
  # shippers
  def consignments(page,inbound_or_outbound=:outbound)
    if employed_by.is_a?(ServiceProvider)
      service_provider_consignments(page, inbound_or_outbound)
    elsif employed_by.is_a?(Shipper)
      shipper_consignments(page)
    end
  end

  def find_outsourced_from_consignment(c_id)
    if c_id.present?
      Lr.where(:outsourced_from_lr_id => c_id).
         where('mediator_id = ? OR service_provider_id = ? OR shipper_id = ?', employed_by_id, employed_by_id, employed_by_id).first
    end
  end

  def find_shipper_consignment(c_id)
    if c_id.present?
      if self.facility.is_primary || search_across_facilities?
      Lr.where(:id => c_id, :is_secondary => false).
         where('mediator_id = ? OR consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by_id, employed_by_id, employed_by_id, employed_by_id).
         first
      else
        _facility_ids = facility_ids
        consignment = Lr.where(:id => c_id, :is_secondary => false).
                         where('mediator_id = ? OR consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by_id, employed_by_id, employed_by_id, employed_by_id).
                         where(:consignor_address_id => _facility_ids).first
        if consignment.blank?
          consignment = Lr.where(:id => c_id, :is_secondary => false).
                           where('mediator_id = ? OR consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by_id, employed_by_id, employed_by_id, employed_by_id).
                           where(:consignee_address_id => _facility_ids).first
        end
        consignment
      end
    end
  end

  # def lr_for_add_by_scan(label, service_provider_id, shipper_id=nil) # for add load lr by scan
  #   return if label.blank?
  #   is_package_label = false
  #   lr = find_deliverable_consignment_by_number(label)
  #   if lr.blank?
  #     lr = Lr.fetch_by_package_label(label, service_provider_id)
  #     is_package_label = true if lr.present?
  #   end
  #   return if lr.blank? || (!is_package_label && lr.total_units != 1)
  #   lr.generate_package_items if lr.package_items.count == 0
  #   [lr, is_package_label]
  # end

  def service_provider_vos(_limit)
    _fids = TranstechHelper.sqlify(facility_ids)

    vo_ids = VehicleOrder.where('service_provider_id = ?', employed_by_id).where("created_at > ?", Time.now-5.days).
                         where(:state => Lr::SHIPMENT_SUMMARY_REPORT_STATUSES).where(serving_facility_at_origin_id: _fids).pluck(:id).sort
    vo_ids = vo_ids.last(_limit)
    query = VehicleOrder.where(id: vo_ids) #unless has_privilege?(:search_consignment_across_facilities)
    query
  end

  def service_provider_consignments(page, inbound_or_outbound=:outbound)

    page_size = 30
    start_date   = 1.days.ago
    end_date     = Date.current + 1.days
    _employed_by_id = employed_by_id

    if self.facility.is_primary || has_privilege?(:search_consignment_across_facilities)
      if inbound_or_outbound == :outbound 
        Lr.where(:archive => false).
           where('service_provider_id = ?', _employed_by_id).
           where(:state => Lr::DASHBOARD_STATUS_WO_DISPATCHED_ARRAY).
           order('id DESC').
           preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
           preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
           limit(page_size).all

      else
        Lr.where(:archive => false).
           where('service_provider_id = ?', _employed_by_id).
           where(:state => Lr::DASHBOARD_STATUS_ARRAY).
           where('delivered_at IS NULL OR (delivered_at BETWEEN ? AND ?)', start_date, end_date).
           order('current_eta ASC').
           preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
           preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
           limit(page_size).all
      end
    else
      _fids = TranstechHelper.sqlify(facility_ids)
      if inbound_or_outbound == :outbound
        data_set = []
        data_set = Lr.where(:service_provider_id => employed_by_id).
                       where(serving_facility_at_origin_id: _fids, state: Lr::DASHBOARD_STATUS_WO_DISPATCHED_ARRAY).
                       order('id DESC, serving_facility_at_origin_id').
                       preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
                       preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
                       limit(page_size).all

        if data_set.size < page_size
          next_set = Lr.where(:service_provider_id => employed_by_id).
                       where(current_location_facility_id: _fids, state: [TransportOrder::DISPATCHED, TransportOrder::CREATED]).
                       order('id DESC').
                       preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
                       preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
                       limit(page_size).all
          data_set = (data_set + next_set).uniq
        end
        if data_set.size < page_size
          next_set = Lr.where(:mediator_id => employed_by.id).
                         where(:state => Lr::DASHBOARD_STATUS_WO_DISPATCHED_ARRAY).
                         where("exists (select '1' from entity_permissions where permissioned_entity_type = ?
                              and permissioned_entity_id = transport_orders.response_id and company_id = ?
                              and facility_id in (?) and (permission_bits & ?) and (facility_role_bits & ?))",
                              Response.to_s, employed_by.id, _fids, READ_WRITE, FACILITY_ORIGIN).
                         order('id DESC').
                         preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
                         preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
                         limit(page_size).all
          data_set = (data_set + next_set).uniq
        end
        data_set.sort_by(&:created_at).paginate(:page => page, :per_page => page_size)
      else
        data_set = Lr.where(:archive => false).where(:service_provider_id => employed_by.id, :serving_facility_at_destination_id => _fids).
                       where(:last_known_transit_point_id => _fids).
                       where(:state => Lr::DASHBOARD_STATUS_ARRAY).
                       where('delivered_at IS NULL').
                       where('current_eta is not null').
                       order('current_eta ASC').
                       preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
                       preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
                       limit(page_size).all
        if data_set.size < page_size
          next_set = Lr.where(:archive => false).where(:service_provider_id => employed_by.id, :serving_facility_at_destination_id => _fids).
                         where(:state => Lr::DASHBOARD_STATUS_ARRAY).
                         where('last_known_transit_point_id not in (?)', _fids).
                         where('delivered_at IS NULL').
                         where('current_eta is not null').
                         order('current_eta ASC').
                         preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
                         preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
                         limit(page_size).all
          data_set += next_set
        end

        if data_set.size < page_size
          next_set = Lr.where(:archive => false).where(:mediator_id => employed_by.id).
                          where(:state => Lr::DASHBOARD_STATUS_ARRAY).
                          where('delivered_at IS NULL').
                          where('current_eta is not null').
                          where("exists (select '1' from entity_permissions where permissioned_entity_type = ?
                              and permissioned_entity_id = transport_orders.response_id
                              and company_id = ? and facility_id in (?) and (permission_bits & ?) and (facility_role_bits & ?))",
                              Response.to_s, employed_by.id, _fids, READ_WRITE, FACILITY_DESTINATION).
                          order('current_eta ASC').
                         preload(:quote, :events, :service_provider, :shipper, :truck_category, :service, :holds, :consignor_address, :consignee_address, :provided_service).
                         preload(manifest_lrs: [:creator, :updater, :loaded_by, {manifest: :events}]).
                         limit(page_size).all
          data_set += next_set
        end
        data_set.uniq.sort_by(&:current_eta)[0..page_size - 1]
      end
    end
  end

  def shipper_consignments(page)
    start_date   = 3.days.ago
    end_date     = Date.current + 1.days
    if self.facility.is_primary
      Lr.where(:archive => false).where(:is_secondary => false).
         #where('consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by.id, employed_by.id, employed_by.id).
         where(shipper_id: employed_by.id).
         where(:state => Lr::DASHBOARD_STATUS_ARRAY).
         where('delivered_at IS NULL OR (delivered_at BETWEEN ? AND ?)', start_date, end_date).
         order('id DESC').
         includes([:quote, :events, :manifests, :service_provider, :truck_category, :service]).paginate(:page => page)
    else
      _employed_by_id = employed_by_id
      Lr.where(:archive => false).where(:is_secondary => false).
         #where('consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by_id, _employed_by_id, _employed_by_id).
         where(shipper_id: employed_by.id).
         where('consignor_address_id in (?) OR consignee_address_id in (?)', facility_ids, facility_ids).
         where(:state => Lr::DASHBOARD_STATUS_ARRAY).
         where('delivered_at IS NULL OR (delivered_at BETWEEN ? AND ?)', start_date, end_date).
         order('id DESC').
         includes([:quote, :events, :manifests, :service_provider, :truck_category, :service]).paginate(:page => page)
    end
  end

  def generate_docket_numbers(_attrs = {})
    facilities_input = []
    if _attrs.present? && _attrs[:pickup_branch_id].present? 
      facilities_input << subscribed_facilities.find_by_id(_attrs[:pickup_branch_id])
    else
      facilities_input << primary_facility
    end
    
    no_of_dockets = docket_numbers_to_generate
    raise ShipxException.new("Too many dockets requested. Please request less than 50" ,self) if no_of_dockets > 50
    
    lr_ranges = employed_by&.lr_ranges_for(:generation, facilities_input)
    
    dockets = {}
    dockets = NumericRange.next_with_range(lr_ranges, no_of_dockets) if lr_ranges.present? && no_of_dockets > 0  
    
    if dockets.present? && dockets[:numbers].present? && dockets[:numbers].size > 0
      
      DocketRequest.transaction do
        docket_params = Hash.new.tap do |hash|
          [:shipper_id, :provided_service_id, :consignor_facility_id, :consignment_type].each{|k| hash[k] = _attrs[k] if _attrs.present? && _attrs[k].present? }
          hash[:requester_id] = self.id
          hash[:requested_count] = no_of_dockets
          hash[:pickup_branch_id] = _attrs.present? && _attrs[:pickup_branch_id].present? ? _attrs[:pickup_branch_id] : primary_facility.id 
          hash[:service_provider_id] = employed_by_id
          hash[:range_id] = dockets[:range_id]
          hash[:first_no_in_range] = dockets[:numbers].first
          hash[:last_no_in_range] = dockets[:numbers].last
          hash[:input_params] = _attrs.try(:to_s) if _attrs.present?
        end
        @docket_request = DocketRequest.new
        @docket_request.attributes =  docket_params.reject{|k,v| !@docket_request.attributes.keys.member?(k.to_s) }
        @docket_request.save!
      end
    end
    dockets 
  end

  def all_active_manifests(from_ui, page=1)
    _status = from_ui ? [Manifest::ACTIVE, Manifest::COMPLETED] : Manifest::ACTIVE
    query = employed_by.manifests.where(status: _status).order('id DESC')

    if facility.try(:is_primary)
      query = query.where("exists (select '1' from planned_stops ps where ps.manifest_id = manifests.id and ps.visible = ?)", true)
    elsif from_ui
      if lane_classification_tags.present?
       lane_ids = employed_by.operational_lanes.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)).map(&:id)
       query    = query.where(lane_id: lane_ids)
      end
      if has_privilege?(:plan_across_facilities)
        query = query.where(status: Manifest::ACTIVE)
      else
        query = query.where("exists (select '1' from planned_stops ps where ps.manifest_id = manifests.id and ps.visible = ? and ps.service_provider_facility_id in (?) and ps.facility_id in (?))", true, facility_ids, all_my_subscribed_facility_ids)
      end
    else
      query = filter_based_on_lane_classification_tag(query)
    end

    if from_ui
      query = query.preload([:lane, :dispatch_events, :active_manifest_lrs, :added_lrs, :visible_planned_stops, :manifest_lrs, {:lrs => [:consignment_invoice]}, :sub_manifests,
                    {:procurement_request => [:quote_service_provider_responses, :lrs, :challans]},
                    {service_option: :service}, :truck_category]).paginate(page: page)
    else
      query = query.preload([{lane: [:shipper, :lane_planning_attribute, {static_route: :stop_sequences}, :service_provider]}, {service_option: [:service, :provided_service_options]}, :events,
                   :visible_planned_stops, :planned_stops, :dispatch_events, :holds, {:procurement_request => [:transport_orders, :quote_service_provider_responses,{ challans: :secondary_transport_orders}]},
                  {manifest_lrs: {lr: [:consignment_invoice, :events, :provided_service_option]}}, :lrs, {:service_provider => [:provided_services]}])
    end

    query
  end

  def get_manifest_list_based_on_type(from_ui, page=1, trip_type)
    query = all_active_manifests(from_ui, page)
    query = query.joins(:lane).where("coordinate_pairs.is_pickup_lane", true)   if trip_type == "is_pickup_trip"
    query = query.joins(:lane).where("coordinate_pairs.is_delivery_lane", true) if trip_type == "is_delivery_trip"

    if trip_type == "is_inbound_trip"
     query = query.joins(:lane).where("coordinate_pairs.is_line_haul_lane = ? or coordinate_pairs.is_feeder_lane = ?", true, true)
     query = query.joins(:planned_stops).where("(planned_stops.dispatch_pending = ? OR planned_stops.unload_pending = ?) AND planned_stops.sequence > ? AND planned_stops.service_provider_facility_id in (?) AND planned_stops.facility_id in (?)", true, true, PlannedStop::ORIGIN_STOP_SEQUENCE, facility_ids, all_my_subscribed_facility_ids)
    end

    if trip_type == "is_outbound_trip"
     query = query.joins(:lane).where("coordinate_pairs.is_line_haul_lane = ? or coordinate_pairs.is_feeder_lane = ?", true, true)
     query = query.joins(:planned_stops).where("(planned_stops.dispatch_pending = ? OR planned_stops.unload_pending = ?) AND planned_stops.sequence < ? AND planned_stops.service_provider_facility_id in (?) AND planned_stops.facility_id in (?)", true, true, PlannedStop::DESTINATION_STOP_SEQUENCE, facility_ids, all_my_subscribed_facility_ids)
    end
    query.paginate(page: page)
  end

  def filter_based_on_lane_classification_tag(query)
    lane_list = employed_by.operational_lanes
    lane_list = lane_list.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)) if lane_classification_tags.present?
    lane_list = has_privilege?(:plan_across_facilities) ? lane_list : lane_list.select { |l| (all_my_subscribed_facility_ids & l.all_points).present? }
    query = query.where(lane_id: lane_list.map(&:id))
    if has_privilege?(:plan_across_facilities)
      query = query
    else
      query = query.where("exists (select '1' from planned_stops ps where ps.manifest_id = manifests.id and ps.visible = ? and ps.service_provider_facility_id in (?))", true, facility_ids)
    end
    query
  end

  def all_active_before_dispatch_manifests
    query = employed_by.manifests.where(status: Manifest::ACTIVE)
    if lane_classification_tags.present?
     lane_ids = employed_by.operational_lanes.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)).map(&:id)
     query    = query.where(lane_id: lane_ids)
    end
    if has_privilege?(:plan_across_facilities)
      query = query
    else
      query = query.where(origin_facility_id: facility_ids)
    end
    query = query.order('id DESC').where("not exists (select 1 from events where eventable_id = manifests.id AND eventable_type = 'Manifest' AND event_type = '#{Event::DISPATCHED}')")
    query.includes([{lane: [:shipper, :lane_planning_attribute, {static_route: :stop_sequences}, :service_provider]}, {service_option: [:service, :provided_service_options]}, 
                  :lrs, {:procurement_request => [:transport_orders, :quote_service_provider_responses, :lrs,{ challans: :secondary_transport_orders}]}, {manifest_lrs: [{lr: [:consignment_invoice, :events, :provided_service_option]}] },
                  :visible_planned_stops, :planned_stops, :dispatch_events, :holds, :events, :truck_category, {:service_provider => [:provided_services]}])
  end

  def all_active_dispatched_manifests
    if subscribed_drivers.blank?
      all_active_manifests(from_ui=true).where("exists (select 1 from events where eventable_id = manifests.id AND eventable_type = 'Manifest' AND event_type = 'Dispatched')")
    else
      query = employed_by.manifests.where(status: Manifest::ACTIVE)
     if lane_classification_tags.present?
       lane_ids = employed_by.operational_lanes.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)).map(&:id)
       query    = query.where(lane_id: lane_ids)
     end
      query.order('id DESC').joins(procurement_request:  :challans).where("transport_orders.state = ? AND transport_orders.driver1_id in (?)", Lr::DISPATCHED, subscribed_drivers.map(&:driver_id)).includes(:lane, :lrs, :visible_planned_stops)
    end
  end

  def participants
    employed_by&.participants.presence || []
  end

  def filter_manifests_by_extension
    dispatched_manifests = all_active_dispatched_manifests.all
    _participants = employed_by.participants
    _returned_val = ExtensionManager.call_extension(:filter_manifests_for_user, _participants, user: self)
    return _returned_val if _returned_val.nil?
    ext_manifests, ignore_default_trips_identified_by_product = _returned_val[0][0], _returned_val[0][1]
    if ext_manifests.nil? 
      return ext_manifests
    elsif ignore_default_trips_identified_by_product
      return ext_manifests
    else
      return is_driver ? ([ext_manifests].flatten.compact.uniq + [dispatched_manifests].flatten.compact.uniq) : [ext_manifests].flatten.compact.uniq
    end
  end

  def find_manifest_by_identifier(identifier)
    manifests = all_active_dispatched_manifests.where("manifests.id = ? or manifests.number = ? or manifests.vehicle_number = ?", identifier, identifier, identifier).all
    manifests.first if manifests.present? && manifests.size == 1
  end

  def find_manifests_by_identifier_v2(identifier, is_branch_user=false)
    return [] unless identifier.present? || is_driver || is_branch_user # Return if it is not driver or branch user with privileges and identifier is not present.
    _trips = filter_manifests_by_extension
    if identifier.present?
      _trips.nil? ? all_active_dispatched_manifests.where("manifests.id = ? or manifests.number = ? or manifests.vehicle_number = ? ", identifier, identifier, identifier).all  : [_trips].flatten.compact.uniq.select{|manifests| manifests.id.try(:to_s).try(:downcase) == identifier.try(:downcase) || manifests.number.try(:downcase) == identifier.try(:downcase) || manifests.vehicle_number.try(:downcase) == identifier.try(:downcase)}
    else
      _trips.nil? ? (is_driver ? all_active_dispatched_manifests.all : []) : ([_trips].flatten.compact.uniq)
    end
  end

  def find_deliverable_consignment_by_number(number)
    employed_by.try(:find_deliverable_consignment_by_number, number)
  end

  def find_deliverable_consignment_by_id(id)
    employed_by.try(:find_deliverable_consignment_by_id, id)
  end

  def can_deliver_to_pay_without_payment?(consignment)
    consignment&.is_full_load? ? has_privilege?(:can_deliver_ftl_topay_without_payment) : has_privilege?(:can_deliver_ptl_topay_without_payment)
  end

  def find_pickable_consignment_by_id(id)
    employed_by&.find_pickable_consignment_by_id(id)
  end

  def find_consignment(c_id)
    current_company = employed_by
    if current_company.is_a?(Shipper)
      find_shipper_consignment(c_id)
    elsif current_company.is_a?(ServiceProvider)
      find_service_provider_consignment(c_id)
    end
  end

  def find_consignment_by_number(c_id)
    current_company = employed_by
    if current_company.is_a?(Shipper)
      find_shipper_consignment_number(c_id)
    elsif current_company.is_a?(ServiceProvider)
      find_service_provider_consignment_number(c_id)
    end
  end

  def find_shipper_consignment_number(c_id)
    if c_id.present?
      if self.facility.is_primary || self.search_across_facilities?
      Lr.where(:number => c_id, :is_secondary => false).
         where('mediator_id = ? OR consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by_id, employed_by_id, employed_by_id, employed_by_id).
         first
      else
        _facility_ids = facility_ids
        consignment = Lr.where(:number => c_id, :is_secondary => false).
                         where('mediator_id = ? OR consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by_id, employed_by_id, employed_by_id, employed_by_id).
                         where(:consignor_address_id => _facility_ids).first
        if consignment.blank?
          consignment = Lr.where(:number => c_id, :is_secondary => false).
                           where('mediator_id = ? OR consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?', employed_by_id, employed_by_id, employed_by_id, employed_by_id).
                           where(:consignee_address_id => _facility_ids).first
        end
        consignment
      end
    end
  end

  def find_service_provider_consignment_number(c_id)
    if c_id.present?
      _employed_by_id = employed_by_id
      Lr.where(:number => c_id).
         where('mediator_id = ? OR service_provider_id = ? OR shipper_id = ?', _employed_by_id, _employed_by_id, _employed_by_id).first
    end
  end

  def find_service_provider_consignment(c_id)
    if c_id.present?
      _employed_by_id = employed_by_id
      Lr.where(:id => c_id).
         where('mediator_id = ? OR service_provider_id = ? OR shipper_id = ?', _employed_by_id, _employed_by_id, _employed_by_id).first
      #current_company = employed_by
      #current_company.lrs.find_by_id(c_id) || current_company.outgoing_lrs.find_by_id(c_id)
    end
  end

  def find_record(model_name, m_id)
  current_company = employed_by
    model_name = model_name.camelize
    if model_name.present? && m_id.present?
      if model_name == 'Manifest' && current_company.is_a?(ServiceProvider)
        current_company.manifests.find_by_id(m_id)
      elsif model_name == 'Quote'
        find_quote(m_id)
      elsif model_name == 'Lr'
        find_consignment(m_id)
      elsif model_name == 'Challan'
        current_company.challans.find_by_id(m_id) || current_company.outgoing_lrs.find_by_id(m_id) || current_company.service_provider_challans.find_by_id(m_id)
      elsif model_name == 'Invoice'
        current_company.find_invoice(m_id)
      elsif model_name == 'Request' || model_name == 'ProposalRequest'
        find_request(m_id)
      elsif model_name == 'ProposalRequestHeader'
        ProposalRequestHeader.where(requester_id: employed_by_id).find(m_id)
      elsif model_name == 'ProposalResponse'
        ProposalResponse.where(service_provider_id: employed_by_id).find(m_id)
      elsif model_name == 'Transtech'
        Transtech.find_by_id(m_id)
      elsif model_name == 'Inventory'
        find_inventory(m_id)
      elsif model_name == 'Contract'
        Contract.find_by_id(m_id)
      elsif model_name == 'Company'
        Company.find_by_id(m_id)
      elsif model_name == 'Facility'
        Facility.find_by_id(m_id)
      elsif model_name == 'Vehicle'
        Vehicle.find_by_id(m_id)  
      elsif model_name == 'Driver'
        Driver.find_by_id(m_id)
      elsif model_name == 'Shipper' || model_name == 'ServiceProvider'
        Company.find_by_id(m_id)
      elsif model_name == 'QuoteServiceProviderResponse'
        QuoteServiceProviderResponse.find_by_id(m_id)
      elsif model_name == 'Driver'
        Driver.find_by_id(m_id)
      elsif model_name == 'TemplateMaster'
        TemplateMaster.find_by_id(m_id)
      elsif model_name == 'AttachedVehicle'
        AttachedVehicle.find_by_id(m_id)        
      elsif model_name == 'VehicleOrder'
        VehicleOrder.find_by_id(m_id)
      elsif model_name == "Payment"
        Payment.find_by_id(m_id)
      elsif model_name == "SupplementaryServiceOrder"
        SupplementaryServiceOrder.find_by_id(m_id)
      elsif model_name == "InternalOrder"
        InternalOrder.find_by_id(m_id)
      elsif model_name == "RevenueBatchHeader" || model_name == "CostBatchHeader"
        BatchHeader.find_by_id(m_id)
      elsif model_name == "ProvisionPeriod"
        ProvisionPeriod.find_by_id(m_id)
      elsif model_name == "RevenueProvisionDetail" || model_name == "CostProvisionDetail"
        ProvisionDetail.find_by_id(m_id)
      elsif model_name == "FileUpload"
        FileUpload.find_by_id(m_id)
      elsif model_name == "Ct::Task"
        Ct::Task.find_by_id(m_id)
      elsif model_name == "SubscribedVehicle"
        SubscribedVehicle.find_by_id(m_id)
      elsif model_name == "PaymentAccount"
        PaymentAccount.find_by_id(m_id)
      elsif model_name == "User"
        User.find_by_id(m_id)
      elsif model_name == "DepsIncident"
        DepsIncident.find_by_id(m_id)
      elsif model_name == "Attachment"
        Attachment.find_by_id(m_id)
      elsif model_name == "Pod"
        Pod.find_by_id(m_id)
      end
    end
  end

  def first_name
    name_array = self.name.split(/\s+/)
    # Giving us problem when a user name is Santhosh (Air Exports)
    # Therefore removing it.
    # if name_array.size > 2 # ie, name is like R K Sharma
    #   name_array[0,2].join(' ') # return R K
    # else
    #   name_array.first
    # end
    name_array.first
  end

  def last_name
    name_array = self.name.split(/\s+/)
    name_array.size > 1 ? name_array.last : nil
  end

  def build_facilities_for_subscription
    all_facility_ids = employed_by.branches.map(&:id)
    subscribed_facility_ids = self.facility_ids
    remaining_facility_ids = all_facility_ids - subscribed_facility_ids
    remaining_facility_users_records = remaining_facility_ids.map do |rf_id|
      self.facility_users.build(:facility_id   => rf_id,
                                  :user_id       => self.id)
    end
    facility_users.map do |fu|
      fu.is_primary    = (fu.facility_id == self.facility_id || fu.facility.primary_user_id == self.id) ? true : false
      fu.is_new_record = fu.new_record? ? true  : false
      fu.is_subscribed = fu.new_record? ? false : true
      fu
    end
  end

  def update_facility_as_subscribed(facility_id)
    FacilityUser.transaction do
        if self.facility_users.find_by_facility_id(facility_id).blank?
           facility = Facility.find_by_id(facility_id)
           facility.update_attributes!(inventory_facility_id: primary_facility&.id)
           facility.facility_users.build(:user_id => self.id,
                                      :is_primary => false,
                                      :is_subscribed => true)
        end
    end
  end

  def update_subscribed_facilities(params)
    subscribed_customer_facilities_clear_cache
    facilities_params = params[:facility_users_attributes]
    to_be_created     = facilities_params.select { |k, v| v["is_new_record"] == "true" && v["is_subscribed"] == "true" }
    to_be_deleted     = facilities_params.select { |k, v| v["is_new_record"] == "false" && v["is_subscribed"] == "false" }
    flag              = true
    FacilityUser.transaction do
      to_be_created.each do |key, value|
        f_id = value['facility_id']
        if self.facility_users.find_by_facility_id(f_id.to_i).blank?
          flag = self.facility_users.create(value) && flag
        end
      end
      to_be_deleted.each do |key, value|
        fu = self.facility_users.find_by_id(value['id'].to_i)
        if fu.present?
          flag = fu.destroy && flag
        end
      end
    end
    flag
  end

  def update_subscribed_tasks(params)
    flag  = true
    conditions = ["user_id = #{params[:user_id]}"]
    conditions << ["task_type_id not in (#{params[:task_types].join(',')})"] unless params[:task_types].blank?
    TaskAssignment.transaction do
      flag = TaskAssignment.where(conditions.join(" and ")).destroy_all
      params[:task_types].each do |task_id|
        flag = TaskAssignment.find_or_create_by(user_id: self.id,task_type_id: task_id)
      end unless params[:task_types].blank?
    end
    flag
  end

  def non_tracking_task_type_ids
    return @fetch_non_tracking_task_type_ids if @fetch_non_tracking_task_type_ids.present?
    @fetch_non_tracking_task_type_ids = shipx_customer&.fetch_non_tracking_task_type_ids || []
  end

  def find_non_tracking_task_by_id(task_id)
    tasks.find_by_id(task_id).presence ||
      Ct::Task.where(id: task_id).where(task_type_id: non_tracking_task_type_ids).first
  end

  def task_query(qry, page=1)
    qry.order(:id).preload(:task_type, :location, :tracking_rule, :group, :task_rule, :customer, :transporter, :trackable, :creator, :operator).paginate(page: page)
  end

  def assigned_tasks(page=1)
    query = Ct::Task.where(status: Ct::Task::OPEN_TASK_STATUSES)
    query = query.where(operator_id: self.id)
    query = query.where(task_type_id: non_tracking_task_type_ids)
    query = query.where("not exists (select 1 from revision_request_headers where id = ct_tasks.trackable_id and entityable_type = ?)", 'Contract')
    task_query(query, page)
  end

  def open_tasks(page=1)
    group_ids = group_assignments.joins(:group).where("ct_groups.active = ?",true).pluck(:group_id)
    task_assigns = task_assignments.joins(:task_type).where("ct_task_types.active = ?",true).pluck(:task_type_id)
    task_type_ids = non_tracking_task_type_ids
    task_type_ids = task_type_ids & task_assigns if task_assigns.present?

    query = Ct::Task.where(status: Ct::Task::OPEN_TASK_STATUSES)
    query = query.where(task_type_id: task_type_ids)
    query = query.where(group_id: group_ids) if group_ids.present?
    query = query.where(location_id: subscribed_facility_ids + [nil]) unless search_across_facilities?
    query = query.where("not exists (select 1 from revision_request_headers where id = ct_tasks.trackable_id and entityable_type = ?)", 'Contract')
    task_query(query, page)
  end

  def sent_tasks(page=1, date=30.days.ago)
    query = tasks.where(task_type_id: non_tracking_task_type_ids).where("created_at > ?", date)
    query = query.where("not exists (select 1 from revision_request_headers where id = ct_tasks.trackable_id and entityable_type = ?)", 'Contract')
    query.order('id desc').preload(:task_type, :location, :tracking_rule, :group, :task_rule, :customer, :transporter, :trackable, :creator, :operator).paginate(page: page)
  end

  def task_count
    @open_tasks_count     = open_tasks.group(:task_type_id).count
    @assigned_tasks_count = assigned_tasks.group(:task_type_id).count

    [@open_tasks_count, @assigned_tasks_count]
  end

  def update_subscribed_groups(params)
    flag  = true
    conditions = ["user_id = #{params[:user_id]}"]
    conditions << ["group_id not in (#{params[:groups].join(',')})"] unless params[:groups].blank?
    TaskAssignment.transaction do
      flag = GroupAssignment.where(conditions.join(" and ")).destroy_all
      params[:groups].each do |group_id|
        flag = GroupAssignment.find_or_create_by(user_id: self.id, group_id: group_id)
      end unless params[:groups].blank?
    end
    flag
  end

  def eligible_for_task_group_id?(group_id)
    group_assignments.size == 0 ||
      group_assignments.detect { |ga| ga.group_id == group_id }.present?
  end

  # def execute_saved_searches
  #   all_saved_searches.map do |saved_search|
  #     [saved_search, ActsAsXapian::Search.new([saved_search.model_name], saved_search.execution_query(self)).matches_estimated]
  #   end
  # end
#instance method
  def all_saved_searches
    #column name conflicts
    SavedSearch.where(facility_id: facility_id, privilege_group_id: privilege_group_id)
  end

  def subscribed_facility_list
    f = subscribed_facilities
    f.map { |f| [f.name, f.id] }.unshift(['Select Facility', nil])
  end

  def subscribed_facility_ids
    @subscribed_facility_ids ||= subscribed_facilities.pluck('facilities.id')
  end

  def subscribed_facilities
    return @subscribed_facilities unless @subscribed_facilities.nil?
    if has_privilege?(:search_consignment_across_facilities)
      @subscribed_facilities = employed_by.facilities
    else
      @subscribed_facilities = facilities
      @subscribed_facilities = managed_area_and_regional_branches if @subscribed_facilities.size == 1
    end
    @subscribed_facilities
  end

  def subscribed_vendor_ids
    @subscribed_vendor_ids ||= subscribed_facilities.preload(:subscribed_vendors).map(&:subscribed_vendor_ids).flatten.uniq.compact
  end

  def vendor_wallets
    return [] unless employed_by.present?
    ledgers = []
    query = employed_by.vendors
    query = query.where(id: subscribed_vendor_ids) unless search_across_facilities?
    _vendor_ids = (query.joins(:ledgers).pluck('companies.id') + query.joins(facilities: :ledgers).pluck('companies.id')).uniq
    employed_by.vendors.where(id: _vendor_ids).preload(:ledgers, facilities: :ledgers).each do |v|
      v.ledgers.each do |l|
        ledgers.push( { owner_name: v.name, secondary_owner_name: nil, ledger: l } ) if l.company_id == employed_by.id
      end
      v.facilities.each do |f|
        f.ledgers.each do |l| 
          ledgers.push ( { owner_name: v.name, secondary_owner_name: f.facility_name_and_code, ledger: l } ) if  l.company_id == employed_by.id
        end
      end
    end
    ledgers.compact.uniq
  end

  def managed_area_and_regional_branches
    primary_facility_id = primary_facility&.id
    employed_by.facilities.where("regional_office_facility_id = ? OR area_office_facility_id = ? OR id =?",primary_facility_id,primary_facility_id,primary_facility_id)
  end



  def facilities_to_subscribe_vendor
    if is_management?
      f = employed_by.facilities
    else
      f  = facilities
    end
    f.map { |f| [f.name, f.id] }
  end

  def primary_facility_with_mandatory_gate_check_in
    [primary_facility].map { |f| [f.name, f.id] }
  end

  def facility_list_to_add_customer
    if is_management?
      f = employed_by.facilities
    else
      f = subscribed_facilities
    end
    f.map { |f| [f.name, f.id] }
  end

  def list_with_name_for_consignment_type(type_internal=false,select_option=true)
    return [] unless company.present?
    list = CategoryCode.code_objects_for(CATEGORY_CODE_CONSIGNMENT_TYPE, company_id)
    if type_internal
      list = list.select{ |cc| ["y", "true"].include?(cc.reference_2.to_s.strip.downcase) }
    else
      list = list.reject{ |cc| ["y", "true"].include?(cc.reference_2.to_s.strip.downcase) }
    end
    if select_option
      list.map { |c| [c.name, c.name, {"data-ref" => c.reference_1}] }.unshift(['Select', nil])
    else
      list.map { |c| [c.name, c.name, {"data-ref" => c.reference_1}] }
    end
  end

  def pickup_subscribed_facility_list
    if has_privilege?(:search_consignment_across_facilities)
      f = employed_by.facilities.where(is_ship_from_address: true)
    else
      f  = facilities.where(is_ship_from_address: true)
    end
    f.map { |f| [f.name, f.id] }.unshift(['Select Facility', nil])
  end

  def pickup_subscribed_facility
    if has_privilege?(:search_consignment_across_facilities)
      f = employed_by.facilities
    else
      f  = facilities
    end
  end

  def subscribed_cities
    f = facility.is_primary ? employed_by.facilities : facilities
    f.map(&:city).uniq
  end

  def subscribed_states
    f = facility.is_primary ? employed_by.facilities : facilities
    f.map(&:state).uniq
  end

  def inventory_facility_list
    inventory_facilities.map { |f| [f.name, f.id] }.unshift(['Select Facility', nil])
  end

  def inventory_facility_ids
    inventory_facilities.map(&:id)
  end

  def inventory_facilities
    @inventory_facilities ||= subscribed_facilities.select { |f| f.track_inventory? }.compact
  end

  def visibility_to_location_level?
    inventory_facilities.select(&:track_inventory_by_location?).present?
  end

  def initiated_quotes
    quotes =  Quote.where(:is_booked => false, :status => Request::DASHBOARD_STATUS_ARRAY, :requester_id => employed_by.id)
    #quotes =  quotes.where(creator_shipper_facility_id: facility_ids) unless has_privilege?(:search_consignment_across_facilities)
    all_facility_ids = subscribed_facility_ids + subscribed_customer_facility_ids
    quotes =  quotes.where("origin_facility_id in (?) OR destination_facility_id in (?)", all_facility_ids, all_facility_ids) unless has_privilege?(:search_consignment_across_facilities)
    quotes.includes(:quote_service_provider_responses, :lrs, :truck_category).order('created_at DESC')
    
    # if self.facility.is_primary
    #   Quote.where(:is_booked => false, :status => Request::DASHBOARD_STATUS_ARRAY).
    #         where("exists (select '1' from entity_permissions where permissioned_entity_type = ?
    #             and permissioned_entity_id = requests.id and company_id = ? and permission_bits & ? = ? ) ",
    #             Request.to_s, employed_by.id, MANAGE, MANAGE).
    #         includes(:quote_service_provider_responses, :lrs, :truck_category).
    #         order('created_at DESC')
    # else
    #   Quote.where(:is_booked => false, :status => Request::DASHBOARD_STATUS_ARRAY).
    #         where("exists (select '1' from entity_permissions where permissioned_entity_type = ?
    #             and permissioned_entity_id = requests.id and company_id = ? and facility_id in (?) and (permission_bits & ? = ?) )" ,
    #             Request.to_s, employed_by.id, facility_ids , MANAGE, MANAGE).
    #         includes(:quote_service_provider_responses, :lrs, :truck_category).
    #         order('created_at DESC')
    # end
  end

  def initiated_quotes_for_shipx_customer
    quotes =  Quote.where(:is_booked => false, :status => Request::DASHBOARD_STATUS_ARRAY, :requester_id => employed_by.id)
    quotes = quotes.where("creator_shipper_facility_id in (?)", subscribed_facility_ids) unless has_privilege?(:search_consignment_across_facilities)
    quotes.includes(:quote_service_provider_responses, :lrs, :truck_category).order("created_at DESC")
  end

  def generate_api_key
    self.api_key = SecureRandom.base64(44).tr('+/=', 'xyz')
  end

  def api_enabled?
    api_key.present?
  end

  def api_enable!
    generate_api_key
    save!
  end

  def api_disable!
    self.api_key = nil
    save!
  end

  def self.can_notify_temp_user?(user, channel)
    case channel
    when EMAIL
      user.try(:email).present? && User.where(email: user.email, notify_by_email: [false, nil]).blank?
    when SMS
      phone = TranstechHelper.normalize_phone(user.try(:mobile_number), false, user.try(:default_country_code))
      phone.present? && User.where(mobile_number: phone, notify_by_sms: [false, nil]).blank?
    else
      false
    end
  end

  def self.authenticate_by_api_key(key)
    user = User.where(:api_key => key, is_disabled: false).first if key.present?
  end

  def enable_user!
    begin
      ActiveRecord::Base.transaction do
        self.is_disabled = false
        self.unsuccessful_login_attempts = 0
        save!
        sso = SSOIntegration::UserApi.new(self, AppRequestConcern.user_access_token)
        sso.transmit_add_group_to_sso
      end
    rescue => e
      Rails.logger.error("SSO Integration:: Error while enabling user: #{e.message}")
      raise e
    end
  end

  def disable_user!(reason=DISABLE_DISABLED_BY_ADMIN)
    begin
      ActiveRecord::Base.transaction do
        self.api_key = self.crypted_password = self.password = nil
        self.is_disabled = true
        self.disabled_at = Time.current
        self.disable_reason = reason
        save!
        sso = SSOIntegration::UserApi.new(self, AppRequestConcern.user_access_token)
        sso.transmit_remove_group_from_sso
      end
    rescue => e
      Rails.logger.error("SSO Integration:: Error while disabling user: #{e.message}")
      raise e
    end
  end

  def lock_user!
    self.is_disabled = true
    self.disabled_at = Time.current
    self.disable_reason = DISABLE_LOCKED_DUE_TO_MULTIPLE_LOGIN_FAILURES
    save!
  end

  def unlock_user?
    self.unsuccessful_login_attempts >= Rails.application.config.shipx_login_attempts_limit &&
      Rails.application.config.shipx_lock_user_after_login_attempts_limit &&
      is_disabled? &&
      (Time.now - disabled_at) > Rails.application.config.shipx_auto_unlock_user_duration
  end

# Very inefficient method.
#   def grouped_consignments_by_lanes(operation_type=:all)
#     time_now = Time.current
#     hash = ActiveSupport::OrderedHash.new
#     planner_lanes(operation_type).each do  |lane|
# Rails.logger.info "########## planner lane #{lane.name} #{Time.now} #{Time.now - time_now}"
#       lrs = lane.all_eligible_lrs(self, time_now)
#       lrs_weight = lrs.map { |lr| lr.weight_in_tonnes.to_f}.sum
#       hash[lane] = {:number_of_consignments => lrs.size,
# 		                :number_of_weights      => lrs_weight.round(3), #sum up weight of lrs
#                     :number_of_manifests    => lane.active_manifests.size,
#                    }
#     end
# Rails.logger.info "########## planner group end #{Time.now} #{Time.now - time_now}"
#     hash
#   end

  def has_access_to_facility?(facility)
    return false if facility.blank?
    facility_id = facility.is_a?(Facility) ? facility.id : facility
    has_privilege?(:search_consignment_across_facilities) || all_my_subscribed_facility_ids.include?(facility_id)
  end

  def my_lanes
    @my_lanes = employed_by.operational_lanes.select { |l| (all_my_subscribed_facility_ids & l.all_points).present? } if @my_lanes.nil?
    @my_lanes
  end

  def planner_lanes(operation_type=:all, shipper_id=nil, org_coordinates=nil, stop = nil, company_group_lane_id = nil, searched_lane = nil)
    query = employed_by.operational_lanes.where(is_planner_lane: true)
    query = query.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)) if lane_classification_tags.present?
    query = query.where(operation_type => true) if [:is_pickup_lane, :is_delivery_lane, :is_feeder_lane, :is_line_haul_lane].include?(operation_type)
    if operation_type == :pickup_line_haul_lane
      query = query.where(is_pickup_lane: true) + query.where(is_line_haul_lane: true)
    end
    query = query.where(is_feeder_lane: [false,nil]) if operation_type == :is_line_haul_lane
    if shipper_id.present?
      shipper = Company.find_by_id(shipper_id)
      query = query.where("shipper_id = ? or company_group_id = ?", shipper_id, shipper.try(:company_group_id))
    end

    if company_group_lane_id.present?
      query = query.where("company_group_id = ?", company_group_lane_id)
    end

    # 🔍 Apply full-text search via Xapian
    if searched_lane.present?
      begin
        xapian_search = ActsAsXapian::Search.new([Lane], searched_lane)
        matching_ids = xapian_search.results.map { |r| r[:model].id }.uniq

        if matching_ids.any?
          query = query.where(id: matching_ids)
        else
          # Return records by using like query
          query = query.where("name like ?", "%#{searched_lane}%")
        end
      rescue => e
        Rails.logger.error("Xapian search failed: #{e.message}")
        # cross checking if xapian failed then we are using like query 
        query = query.where("name like ?", "%#{searched_lane}%")
      end
    end

    query = query.where(origin_coordinate_id: org_coordinates) if org_coordinates.present?
    if stop.present? && (operation_type == :is_line_haul_lane || operation_type == :is_feeder_lane)
     dest_coordinates = [stop.coordinate.try(:id), stop.inventory_facility.try(:coordinate).try(:id), stop.subscribed_facility_coordinates_ids].flatten.uniq.compact
     query = query.includes(static_route: :stop_sequences).where("destination_coordinate_id in (?) or stop_sequences.facility_id = ?", dest_coordinates, stop&.id)
    end
    if has_privilege?(:plan_across_facilities)
    elsif [:is_line_haul_lane, :is_feeder_lane].include?(operation_type)
      query = query.where('exists (select 1 from coordinates where coordinates.id = coordinate_pairs.origin_coordinate_id AND coordinates.coordinatable_type = ? AND coordinates.coordinatable_id in (?)) OR exists (select 1 from coordinates where coordinate_pairs.is_round_trip =? AND coordinates.id = coordinate_pairs.destination_coordinate_id AND coordinates.coordinatable_type = ? AND coordinates.coordinatable_id in (?))', "Facility", all_my_subscribed_facility_ids, true, "Facility", all_my_subscribed_facility_ids)
    else
      query = query.select { |l| can_create_manifest?(l) }
    end
    query.sort_by { |l| l.planner_sort_sequence(facility_id) }
  end

  def pickup_planner_lane_list
    planner_lanes(:is_pickup_lane).reject(&:is_generic_lane).map{|l| [l.name, l.id]}.select_dropdown("Lane")
  end

  def pickup_line_haul_planner_lane_list
    planner_lanes(:pickup_line_haul_lane).reject(&:is_generic_lane).map{|l| [l.name, l.id]}.select_dropdown("Lane")
  end

  def can_create_manifest?(lane)
    return false unless lane.present?
    _facility_id = lane.origin_facility_id
    _facility_id = lane.destination_facility_id if _facility_id.blank? && lane.is_pickup_lane
    if has_privilege?(:plan_across_facilities)
     true
    else
    _facility_id.present? && all_my_subscribed_facility_ids.include?(_facility_id)
    end
  end

  def all_my_subscribed_facility_ids
    return @all_my_subscribed_facilities if @all_my_subscribed_facilities.present?
    @all_my_subscribed_facilities = Array.new.tap do |arr|
      arr.concat(subscribed_facility_ids)
      arr.concat(subscribed_customer_facility_ids)
    end.compact.uniq
  end

  def subscribed_internal_order_ids
    return @subscribed_internal_order_ids if @subscribed_internal_order_ids.present?
    @subscribed_internal_order_ids = InternalOrder.where(invoice_facility_id: all_my_subscribed_facility_ids).pluck(:id)
  end

  def lane_list(lane=nil)
    if lane
      lane = [lane]
      lane.map { |l| [l.name, l.id] }
    else
      if @my_lane_list.nil?
        @my_lane_list = employed_by.operational_lanes
        @my_lane_list = @my_lane_list.joins(:tags).where("tags.id in (?)", lane_classification_tags.map(&:id)) if lane_classification_tags.present?
        @my_lane_list = has_privilege?(:plan_across_facilities) ? @my_lane_list : @my_lane_list.select { |l| (all_my_subscribed_facility_ids & l.all_points).present? }
        @my_lane_list = @my_lane_list.map { |l| [l.name, l.id] }.unshift(['Select Lane', nil])
      end
      @my_lane_list
    end
  end

  def user_privilege_symbols
    if @privilege_symbols.nil?
      if self.system_privilege?
        @privilege_symbols = employed_by.company_privilege_symbols
      elsif self.privilege_group.present?
        @privilege_symbols = privilege_group.privilege_symbols
      else
        @privilege_symbols = []
      end
    end
    @privilege_symbols
  end

  def has_privilege?(privilege_symbol)
    if (system_privilege?)
      employed_by.present? && employed_by.has_company_privilege?(privilege_symbol)
    else 
      employed_by.present? && (employed_by.has_company_privilege?(privilege_symbol) || privilege_group.try(:company).try(:has_company_privilege?, privilege_symbol)) &&
                                  user_privilege_symbols.include?(privilege_symbol.to_s)
    end
  end

  def privilege_group_name
    system_privilege? ? SYSTEM_PRIVILEGE_GROUP_NAME : privilege_group.try(:name)
  end

  def all_inventory
    # for testing. Will change since only thru xapian it will come here
    # all.select{|i| user.facility_ids.include?(i.facility_id) || [i.owner, i.manufacturer_id].include?(user.employed_by_id)}
    #find(:all, :conditions => ["facility_id in (?) OR owner_id = ? OR manufacturer_id = ?", user.facility_ids, user.employed_by_id, user.employed_by_id])
    if search_across_facilities?
      Inventory.where("facility_id in (select id from facilities where company_id = ?) OR
                       ( (owner_id = ? OR manufacturer_id = ?)
                         AND facility_id not in (select id from facilities where company_id = ?)
                       )", employed_by_id, employed_by_id, employed_by_id, employed_by_id)
    else
      Inventory.where("facility_id in (?) OR
                       ( (owner_id = ? OR manufacturer_id = ?)
                         AND facility_id not in (select id from facilities where company_id = ?)
                       )", subscribed_facility_ids, employed_by_id, employed_by_id, employed_by_id)
    end.where("quantity <> ?", 0).
    order('updated_at desc, owner_id, product_id, facility_id, location desc').preload(:product, {facility: :company}, :owner)
  end

  def active_invoices(invoice_type, page=1, type=nil)
    query = case invoice_type 
            when CUSTOMER then employed_by.customer_invoices.external
            when VENDOR then employed_by.vendor_invoices.external
            when INTERNAL then employed_by.customer_invoices.internal
            end

    statuses = invoice_type == VENDOR && !self.employed_by.shipx_customer? ? Invoice::CUSTOMER_DASHBOARD_STATUSES : Invoice::DASHBOARD_UNSUBMITTED_STATUS_ARRAY
    query = query.where(status: statuses)
    
    if Invoice::INVOICE_CREDIT_DEBIT_TYPES.include?(type)
       type = type
    else
       type = [Invoice::INVOICE_TYPE_STANDARD, nil]
    end
    query = query.where(invoice_type: type)
    
    unless has_privilege?(:can_search_across_companies)
      if company_classification_tag_ids.present?
         company_type = invoice_type == CUSTOMER ? :shipper_id : :vendor_id
         query = query.where(company_type => associated_company_ids_by_tags)
      else
        query = query.where(shipper_id: subscribed_customer_ids) if invoice_type == CUSTOMER && !search_across_facilities?
      end
    end

    unless search_across_facilities?
      fids = subscribed_facility_ids
      if invoice_type == INTERNAL
        query = query.eager_load(:transport_order_contract).where("vendor_facility_id in (?) OR contracts.bill_processing_facility_id in (?) OR customer_facility_id in (?)",fids,fids,fids)
      else
       facility_type = invoice_type == CUSTOMER ? :vendor_facility_id : :customer_facility_id
       query = query.eager_load(:transport_order_contract).where("#{facility_type} in (?) OR contracts.bill_processing_facility_id in (?)",fids,fids)
      end
    end
    query.paginate(page: page, per_page: 20)
  end

  def associated_company_ids_by_tags
    return [] unless company_classification_tag_ids.present?
    @associated_company_ids_by_tags ||= Company.joins(:tag_relationships).where(tag_relationships: {tag_id: company_classification_tag_ids}).pluck(:id)
  end 

  def active_reconciliations(invoice_type, page=1)
    query = invoice_type == CUSTOMER ? employed_by.customer_reconciliations : employed_by.vendor_reconciliations
    query = query.where(status: Reconciliation::DASHBOARD_STATUS_ARRAY).order("created_at DESC")

    unless has_privilege?(:can_search_across_companies)
      if company_classification_tag_ids.present?
        company_type = invoice_type == CUSTOMER ? :customer_id : :vendor_id
        query = query.where(company_type => associated_company_ids_by_tags)
      else
        query = query.where(customer_id: subscribed_customer_ids) if invoice_type == CUSTOMER && !search_across_facilities?
      end
    end
    
    query.paginate(page: page, per_page: 20)
  end

  def shipx_customer
    @shipx_customer ||= employed_by.shipx_customer
  end

  def notification_mailer_template_path
    template_path = ["notification_mailer"]
  end

  def short_code
    shipx_customer.try(:short_code) || 'shipX.in'
  end

  def get_originating_manifest(manifest_no, options={})
    return nil unless manifest_no.present?
    m = Manifest.find_by_number(manifest_no.strip)
    return m if m.present? && m.active? && [facility_ids & m.pickup_points].present? && (!options[:only_parcel] || !m.ftl?)
  end

  def get_arriving_manifest(manifest_no, options={})
    return nil unless manifest_no.present?
    m = Manifest.find_by_number(manifest_no.strip)
    return m if m.present? && (m.active? || m.completed? ) && [facility_ids & m.drop_points].present? && (!options[:only_parcel] || !m.ftl?) && m.can_be_trailer_unloaded?(facility_ids)
  end

  def password_constraints
    password_validator.constraints
  end

  def customer_facilities
    @customer_facilities ||= Facility.where(inventory_facility_id: facility_id)
  end

  def primary_and_customer_facilities
    ([facility] + customer_facilities).compact.uniq
  end


  def customer_pickup_facilities
    customer_facilities.where(is_ship_from_address: true)
  end

  def customer_drop_facilities
    customer_facilities.where(is_ship_to_address: true)
  end

  def subscribed_customer_facilities(hold_check=false, address_type=nil, primary_customer_id=nil)
    facility_ids = subscribed_customer_facility_ids(hold_check, address_type, primary_customer_id)
    Facility.where(id: facility_ids).preload(:company).all
  end

  def subscribed_customer_facility_ids(hold_check=false, address_type=nil, primary_customer_id=nil)
    if primary_customer_id.present?
      facility_ids = actual_subscribed_customer_facility_ids(hold_check, address_type, primary_customer_id)
    else
      key = User.cache_key('subscribed_customer_facility_ids', nil, id, hold_check, address_type)

      facility_ids = User.cache_fetch(expires_in = 6.hours, key) do
        actual_subscribed_customer_facility_ids(hold_check, address_type, primary_customer_id)
      end
    end
    facility_ids
  end

  def actual_subscribed_customer_facility_ids(hold_check=false, address_type=nil, primary_customer_id=nil)
    if primary_customer_id.present?
      primary_customer = Company.find_by_id(primary_customer_id)
      return [] if primary_customer.blank? || (hold_check && primary_customer.holds.present?)
    end

    facility_list = Facility.where(inventory_facility_id: facility_ids)
    facility_list = case address_type 
                    when "ship_from" then facility_list.where(is_ship_from_address: true)
                    when "ship_to" then facility_list.where(is_ship_to_address: true)
                    else facility_list
                    end
    facility_list = facility_list.select([:id, :company_id])
    facility_company_ids = facility_list.map(&:company_id).uniq.compact

    customer_ids = []

    _company = primary_customer.presence || company
    customer_ids = _company.customer_relationships.where(customer_id: facility_company_ids).pluck(:customer_id)

    customer_ids += shipx_customer.hub_company_relationships.where(hub_company_id: facility_company_ids).pluck(:hub_company_id) if shipx_customer.present?
    customer_ids = Company.where(id: customer_ids).where("not exists  (select '1' from holds where entityable_id = companies.id && entityable_type = 'Company')").pluck(:id) if hold_check

    customer_ids += [primary_customer.id] if primary_customer.present?
    customer_ids = customer_ids.uniq.compact
    
    facility_list = facility_list.select { |f| f.company_id.present? && customer_ids.include?(f.company_id) }
    facility_ids = facility_list.map(&:id)

    # if no primary customer facility is associated to user, show all primary customer facilities matching type
    if primary_customer.present? && !facility_list.map(&:company_id).include?(primary_customer.id)
      query = primary_customer.facilities
      query = query.ship_to_branches if address_type.to_s == "ship_to"
      query = query.ship_from_branches if address_type.to_s == "ship_from"
      facility_ids += query.pluck(:id)
    end

    facility_ids.uniq
  end

  def subscribed_customer_from_secondary_customer_facilities
    return @customer_ids if @customer_ids.present?
     subscribed_facilities_company_ids = Facility.where(inventory_facility_id: subscribed_facility_ids).pluck('company_id')
     customer_ids = CompanyRelationship.where(customer_id: subscribed_facilities_company_ids).pluck('vendor_id')
     @customer_ids = company.customer_relationships.where(customer_id: customer_ids.uniq.compact).pluck('customer_id')
   end

  def subscribed_customer_facilities_clear_cache
    keys = []
    keys << User.cache_key('subscribed_customer_facility_ids', nil, id, true, "ship_from")
    keys << User.cache_key('subscribed_customer_facility_ids', nil, id, true, "ship_to")
    keys << User.cache_key('subscribed_customer_facility_ids', nil, id, true, nil)

    keys << User.cache_key('subscribed_customer_facility_ids', nil, id, false, "ship_from")
    keys << User.cache_key('subscribed_customer_facility_ids', nil, id, false, "ship_to")
    keys << User.cache_key('subscribed_customer_facility_ids', nil, id, false, nil)
    keys.compact.each do |key|
      User.cache_delete('subscribed_customer_facility_ids', key, self)
      true
    end
  end

  def subscribed_customer_facilities_for_customer(customer)
    return [] unless company.primary_customers.include?(customer)
    _facility_ids = facility_ids
    _primary_facility_id = company.primary_facility_id #In pickup branch method under company model used
    #customer.facilities.select {|f| ([f.id, f.inventory_facility_id] & facility_ids).present? || pickup_regions.detect{ |r| r.matches?(city: f.city, state: f.state, pin: f.pin) }} #If still we need region then we can enable this line
    customer.facilities.select {|f| ([f.id, f.inventory_facility_id, _primary_facility_id] & _facility_ids).present? }
  end

  # def pickup_regions
  #   return @pickup_regions unless @pickup_regions.nil?
  #   region_ids = facilities.pluck(:pickup_region_id).compact.uniq
  #   @pickup_regions = region_ids.present? ? Region.where(id: region_ids).preload(:region_details) : []
  # end

  def subscribed_customer_ids
    @subscribed_customer_ids ||= Facility.where(id: subscribed_customer_facility_ids).pluck(:company_id).uniq
  end

  def my_company_ids
    @my_company_ids = (subscribed_customer_ids + [employed_by_id]).compact.uniq
  end

  def my_company_id?(company_id)
    company_id.present? && my_company_ids.include?(company_id)
  end

  def my_facility_or_my_customer_facility?(fid)
    facility_ids.include?(fid) || subscribed_customer_facility_ids.include?(fid)
  end

  def can_add_lr_to_manifest?(manifest, lr)
    return false if manifest.blank? || lr.blank? || facility_id.blank?
    return false if manifest.dispatched_from?(facility_id)
    if manifest.line_haul?
      return false unless [lr.current_location_facility_id, lr.serving_facility_at_origin_id].compact.include?(facility_id)
      if manifest.planned_stops.size > 0
        return false if manifest.visible_planned_stops.sort_by(&:sequence).first.try(:facility_id) != facility_id
      else
        return false if manifest.lane.try(:origin_facility_id) != facility_id
      end
    end
    lr.can_add_to_manifest?(manifest)
  end

  def can_add_lr_to_manifest_after_dispatch?(manifest, lr)
    has_privilege?(:can_add_lr_after_dispatch) && lr.can_add_to_manifest?(manifest)
  end

  def consignment_origin_facilities(type=nil, hold_check=false,address_type=nil, customer_id = nil)
    type == :record_internal ?  pickup_subscribed_facility : subscribed_customer_facilities(hold_check, address_type, customer_id)
  end

  def consignment_destination_facilities(consignor_facility_id=nil, type=nil, oc=nil)
    if type == :record_internal
      employed_by.facilities.includes(:company, :primary_user)
    else
      return [] if consignor_facility_id.blank?
      consignor_facility = Facility.find_by_id(consignor_facility_id) if consignor_facility_id.present?
      company = consignor_facility.present? ? consignor_facility.company : employed_by
      if oc == "false"
        #ShipxFileCache.through_cache("ship_from_consignment_destination_facilities_company_id_#{company.id}", [:full_name_with_code, :id], 500) do
          company.find_ship_from_customer_facilities
         #end
      else
      #ShipxFileCache.through_cache("consignment_destination_facilities_company_id_#{company.id}", [:full_name_with_code, :id], 500) do
         company.find_ship_to_customer_facilities
         #end
      end
    end
  end

  def accessible_shared_reports
    shared_reports = SavedReport.where(creator_company_id: employed_by_id, is_public: true)
    if !self.system_privilege? && self.privilege_group_id.present?
      shared_reports = shared_reports.select { |report| (report.privilege_group_list.blank? && report.subscribed_users_list.blank? ) || report.privilege_group_list.include?(self.privilege_group_id.to_s) || report.subscribed_users_list.include?(self.id.to_s) }
    end
    shared_reports
  end

  def custom_reports
    CustomReport.all.select { |cr| has_privilege?(cr.privilege_name) }
  end

  def label_print_template(template_base_name, company_ids = [])
    return nil unless template_base_name.present?
    template = TemplateHelper.template(ANDROID_TEMPLATE, template_base_name, company_ids)
    unless template.blank?
      json = File.read("#{template}")
      data = JSON.parse(json)
      data
    end
  end

  def facility_list(m=nil)
    if m.present?
      _stops = m.planned_stops
      list = facilities.map{|f| [f.full_name, f.id,
                                 {'data-curr_arr_time' => (_stops.map(&:facility_id).flatten.include?(f.id) ? 
                                                           (ps = _stops.detect{|s| s.facility_id == f.id}; (ps.try(:curr_arrival_time).presence || 0) + ps.try(:tolerance_time, m.schedule_code).to_i.minutes) : 0)}]}
    else
      list = facilities.map { |f| [f.full_name, f.id] }
    end
    return list
  end

  def facility_list_with_code
    list = facilities.map { |f| [(f.code.present? ? (f.print_name + " ("+f.try(&:code) +")") : (f.print_name)), f.id] }
    return list.sort
  end

  def transit_event_recordable_consignments(count_num, service_provider_id, pickup_branch_id, service_id, last_updated, current_company_id)
    time_gap = DateTime.now - 24.hours if last_updated == "24 Hours ago"

    if employed_by.id == service_provider_id.to_i
      query = employed_by.lrs.where(state: 'dispatched').
                              where(serving_facility_at_origin_id: pickup_branch_id).
                              where(provided_service_option_id: service_id)
    else
      pso = ProvidedServiceOption.find_by_id(service_id)
      query = employed_by.challans_or_outgoing_lrs.where(state: 'dispatched').
                              where(service_provider_id: service_provider_id).
                              where(consignor_address_id: pickup_branch_id).
                              where(provided_service_option_id: get_pso_id(service_provider_id, pso))
      query = query.where("outsourced_from_lr_id IS NOT NULL") unless pso.is_full_load_service?
    end

    query = query.where('not exists (select 1 from events where eventable_id = transport_orders.id and eventable_type = ? and event_type = ? and occurred_at > ?)', 'TransportOrder', Event::VEHICLE_REACHED, time_gap)
    return query.limit(count_num)
  end

  def invoice_recordable_consignments(count_num, service_provider_id, pickup_branch_id, service_id, rp_date)
    if employed_by.id == service_provider_id.to_i
      query = employed_by.lrs.where(serving_facility_at_origin_id: pickup_branch_id.to_i).
                              where(provided_service_option_id: service_id.to_i).
                              where("ready_for_pickup_at <= ?", rp_date.to_date.end_of_day).
                              where("invoice_number is NULL OR invoice_number = ''").eager_load(:transport_order_extension).where('transport_order_extensions.multi_invoice = ?', false)
    else
      pso = ProvidedServiceOption.find_by_id(service_id)
      query = employed_by.outgoing_lrs.where(consignor_address_id: pickup_branch_id.to_i).
                                       where(service_provider_id: service_provider_id.to_i).
                                       where(provided_service_option_id: get_pso_id(service_provider_id, pso)).
                                       where("ready_for_pickup_at <= ?", rp_date.to_date.end_of_day).
                                       where("invoice_number is NULL OR invoice_number = ''").eager_load(:transport_order_extension).where('transport_order_extensions.multi_invoice = ?', false)
    end
    return query.limit(count_num)
  end

  def get_pso_id(service_provider_id, pso)
    sp = Company.find_by_id(service_provider_id)
    ser_opt_id = pso.try(:service_option_id)
    return unless sp.present? && ser_opt_id.present?
    sp.provided_service_options.where(service_option_id: ser_opt_id).first.try(:id)
  end

  def deliverable_consignments(count_num, dispatch_date, delivery_branch_id, service_provider_id)
    @all_consignments = []
    number = (count_num * 1.2).to_i

    query = employed_by.lrs.where(state: 'dispatched').
                            where("dispatch_date <= ?", dispatch_date.to_datetime.end_of_day).
                            where(serving_facility_at_destination_id: delivery_branch_id)
    if employed_by.id != service_provider_id.to_i
      query = query.where('exists (select 1 from transport_orders t, requests r where t.request_id = r.id and t.service_provider_id = ? and r.requestable_type = ? and r.requestable_id = transport_orders.id)', service_provider_id, 'TransportOrder')
    end

    query.find_in_batches(:batch_size => number) do |consignments|
        @all_consignments.push(*consignments.select(&:can_be_delivered?).compact.uniq)
        break if @all_consignments.count >= count_num
    end
    return @all_consignments[0..(count_num - 1)]
  end


  def subscribed_event_type?(entity_type, event_name)
    return true if system_privilege?
    entity_type = "Manifest" if entity_type == "ManifestLr"
    subscribed_event_types.detect { |set| set.entity_type == entity_type && set.name == event_name }.present?
  end

  def subscribed_creatable_event_types?(entity_type,event_name)
    return true if system_privilege?
    entity_type = "Manifest" if entity_type == "ManifestLr"
    subscribed_event_types.detect { |set| set.entity_type == entity_type && set.name == event_name && set.can_create == true }.present?
  end

  def subscribed_lr_event_types
    EventMasterRecord.where(entity_type: 'Lr').select { |em| subscribed_event_type?(em.entity_type, em.name) }
  end

  def subscribed_facility?(facility_id)
    f = facilities.where(id: facility_id)
    f.present? || is_management? ? true : false
  end

  def add_data_security_to_lr_search
    return "" if admin? || has_privilege?(:search_consignment_across_facilities)
    facility_ids.blank? ? " AND (pickup_branch_id: 0)" :
              " AND (#{facility_ids.map { |fid| ["pickup_branch:#{fid}", "delivery_branch:#{fid}"] }.flatten.uniq.join(" OR ")})"
  end

  def add_data_security_to_invoice_search(invoice_type)
    return "" if admin?
    conditions = ""
      unless has_privilege?(:can_search_across_companies)
        if company_classification_tag_ids.present?
          company_type = invoice_type == CUSTOMER ? :customer : :sender
          conditions = conditions + " AND (#{associated_company_ids_by_tags.map { |cid| ["#{company_type}:#{cid}"] }.flatten.uniq.join(" OR ")})"
        elsif subscribed_customer_ids.blank?
          conditions = conditions + " AND (customer: 0)"
        else
          conditions = conditions + " AND (#{subscribed_customer_ids.map { |cid| ["customer:#{cid}"] }.flatten.uniq.join(" OR ")})" if invoice_type == CUSTOMER && !search_across_facilities?
        end
      end
      conditions
  end

  def service_option_list
    pso_list = provided_service_option_list
    psos = employed_by.provided_service_options.where(id: pso_list.map{|k,v| v}).all
    pso_list.map{|k,v| [k, psos.detect{|pso| pso.id == v}.try(:service_option_id)] }
  end

  def provided_service_option_list(transportation=nil, is_full_load=nil, source='all', service_for= ProvidedService::BOTH_SIDE)
    return [] unless defined?(employed_by.provided_service_option_list)
    pso_list = employed_by.provided_service_option_list_with_attrs(transportation, is_full_load, source, service_for)
    if !facility.is_primary? && subscribed_provided_service_option_ids.present?
      pso_list = pso_list.select { |pso| subscribed_provided_service_option_ids.include?(pso[1]) }
    end
    pso_list
  end

  def get_common_list_for_shipper_configuration(transportation=nil, is_full_load=nil, source='all', service_for= ProvidedService::BOTH_SIDE)
    return [] unless defined?(employed_by.provided_service_option_list)
    pso_list = employed_by.common_provided_service_option_list_with_attrs(transportation, is_full_load, source, service_for)
    if !facility.is_primary? && subscribed_provided_service_option_ids.present?
      pso_list = pso_list.select { |pso| subscribed_provided_service_option_ids.include?(pso[1]) }
    end
    pso_list
  end

  def name_and_privilege_group
    "#{name} - #{privilege_group_name}"
  end

  def find_saved_report(saved_report_id)
    return nil if saved_report_id.blank?
    saved_reports.find_by_id(saved_report_id).presence ||
      (is_management? && employed_by.saved_reports.find_by_id(saved_report_id)).presence ||
      accessible_shared_reports.detect { |sr| sr.id == saved_report_id.to_i }
  end

  def search_across_facilities?
    has_privilege?(:search_consignment_across_facilities)
  end

  def shipper_ids_for_facilities(in_facilities)
    return unless in_facilities&.compact.present?

    _facility_ids = in_facilities.compact.map(&:id).uniq
    _facility_ids = (facility_ids & _facility_ids) unless search_across_facilities?
    return unless _facility_ids.present?

    customer_ids = Facility.where(inventory_facility_id: _facility_ids).where(is_ship_from_address: true).where('company_id <> ?', employed_by&.id).pluck(:company_id)
    return unless customer_ids.present?

    customers = employed_by.primary_customers.where(id: customer_ids)
    customers = customers.where("not exists  (select '1' from holds where entityable_id = companies.id && entityable_type = 'Company')")
    customers = customers.where("not exists (select 1 from shipx_customers where company_id =  companies.id)")
    customers = customers.pluck(:id)
  end

  def user_shippers(type="external", hold_check=false, exclude_shipx_customer=false, for_inbound_shipment = false)
    if type == 'external'
      if has_privilege?(:can_search_across_companies)
        customers = employed_by.primary_customers
      else
        customers = employed_by.primary_customers
        customers = customers.where(id: associated_company_ids_by_tags) if company_classification_tag_ids.present?
         
        unless search_across_facilities?
          customer_ids = subscribed_customer_ids
          customer_ids += subscribed_customer_from_secondary_customer_facilities if for_inbound_shipment
          customers = customers.where(id: customer_ids)
        end
      end
      customers = customers.joins("LEFT JOIN `holds` ON `holds`.`entityable_id` = `companies`.`id` AND `holds`.`entityable_type` = 'Company'").where("holds.entityable_id is null") if hold_check
      customers = customers.joins("LEFT JOIN `shipx_customers` ON `shipx_customers`.`company_id` = `companies`.`id`").where("shipx_customers.company_id is null")  if exclude_shipx_customer
      customers = customers.select('companies.id, companies.name, companies.code, companies.eway_bill_process_requirement').all
    else
      customers = [employed_by]
    end
    customers.presence || []
  end

  def shipper_list(type='external', hold_check=false, exclude_shipx_customer=false, for_inbound_shipment = false)
    user_shippers(type, hold_check, exclude_shipx_customer, for_inbound_shipment).map{ |c| ["#{c.name}(#{c.code})", c.id, {"data-eway_req" => c.eway_process_required?} ] }.unshift ['Select ', nil, {"data-eway_req" => false}]
  end

  def react_shipper_list(type='external', hold_check=false)
    if type == 'external'
      customers = user_shippers(type, hold_check).map{ |c| {label: "#{c.name} #{c.code.present? ? '('+c.code+')' : '' }", value: c.id} }
    else
      customers = [{label: "#{employed_by.name} #{employed_by.code.present? ? '('+employed_by.code+')' : '' }",value: employed_by.id}]
    end
    customers.unshift({label: "Select All", value: "nil"})
  end

  def subscribed_or_primary_customer_list
    customer_ids = subscribed_customer_ids.delete_if{|id| id == employed_by_id}.compact
    customer_ids = customer_ids - employed_by.hub_companies.map(&:id)
    customer_ids.present? ? Company.where(id: customer_ids).map{|c| [ c.code.present? ? "#{c.name}(#{c.code})" : c.name, c.id]} : employed_by.primary_customer_list
  end

  def loadable_trips(page=1)
    return [] unless employed_by.present?
    _facility_ids = facility_ids
    employed_by.challans_or_outgoing_lrs.
                where(state: Lr::CREATED, type: 'Challan').
                order("id desc").
            		select{ |c| _facility_ids.include?(c.requestable_pickup_branch_id) }.
            		paginate(page: page)
  end

  def loadable_challans(state,page=1)
    return [] unless employed_by.present?
    _facility_ids = facility_ids
    employed_by.service_provider_challans.
                where(state: state, type: Challan.name).
                order("id desc").
                #select{ |c| _facility_ids.include?(c.serving_facility_at_origin_id) }.
                paginate(page: page)
  end

  def dashboard_challans(page=1)
    challans = []
    if employed_by.present?
      query = employed_by.challans_or_outgoing_lrs.where(state: Lr::DASHBOARD_STATUS_ARRAY).where('service_provider_id != ?', employed_by_id)
      if Rails.application.config.limit_challan_visibility_by_facility && !has_privilege?(:search_consignment_across_facilities)
        query = query.eager_load(:transport_order_extension).where("transport_order_extensions.manage_by_facility_id": (facility_ids << nil))
      end
      challans = query.order('transport_orders.id DESC').limit(180).all
    end
    challans.paginate(page: page)
  end

  def random_user_token
    SecureRandom.base64(20)
  end

  def term_acceptance_required?
    (employed_by.try(:accepted_term_required) || Transtech.tt.try(:accepted_term_required)) && !accepted_term_at.present?
  end

  def contact_details(delim="/ ")
    [name, mobile_number, email].select(&:present?).join(delim)
  end

  def company_code
    employed_by.try(:code)
  end

  def company_name
    company.try(:name)
  end

  def company_website
    company.try(:website)
  end

  def update_tracked_fields(remote_ip)
    self.last_sign_in_at, self.current_sign_in_at = self.current_sign_in_at, Time.now
    self.last_sign_in_ip, self.current_sign_in_ip = self.current_sign_in_ip, remote_ip
    self.sign_in_count = sign_in_count.to_i + 1
    save
  end

  def attached_vehicle_dashboard(type, expired=false)
    if type == 'leased'
      active_attached_vehicles(expired)
    else
      active_provided_vehicles(expired)
    end
  end

  def active_attached_vehicles(expired=false)
    if expired
      query = leased_vehicles.where('ends_at < ?', Time.current)
    else
      query = leased_vehicles.where('ends_at >= ?', Time.current)
    end
    query
  end

  def pickup_branch_id_for(for_company)
    for_company_id = for_company.is_a?(Company) ? for_company.id : for_company
    return nil unless for_company_id.present? && self.company_id == for_company_id && facility.present?
    return facility.try(:id) if facility.company_id == for_company_id && facility.is_ship_from_address?
  end

  def pickup_branch_id_for_shipper(for_company, shipper)
    for_company_id = for_company.is_a?(Company) ? for_company.id : for_company
    shipper_id = shipper.is_a?(Company) ? shipper.id : shipper
    return nil unless shipper_id.present? && for_company_id.present? && facility.present? && facility.company_id == self.company_id

    if self.company_id == for_company_id
      facility.id if Facility.where(company_id: shipper_id, inventory_facility_id: facility.id).exists?
    elsif self.company_id == shipper_id
      facility.inventory_facility_id if facility.inventory_facility_id.present? && Facility.where(company_id: for_company_id, id: facility.inventory_facility_id).exists?
    end
  end

  def active_provided_vehicles(expired=false)
    if expired
      query = provided_vehicles.where('ends_at < ?', Time.current)
    else
      query = provided_vehicles.where('ends_at >= ?', Time.current)
    end
    query
  end

  def email_template(current_company=nil)
    'reset_password'
  end

  def reset_password_xml
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('name', self.try(:name))
      op[:builder].tag!('email', self.try(:email))
      op[:builder].tag!('password', self.password)
      op[:builder].tag!('host', ShipxConfig::CURRENT_HOST_NAME)
    end

    methods = []
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'user')
  end

  def fetch_user_subscribed_generic_lanes
    shipper_ids = shipper_list.map{|k,v| v}.compact
    Lane.where(service_provider_id: self.employed_by.id, shipper_id: shipper_ids, is_generic_lane: true)
  end

  def search_consignment_by_number(number)
    employed_by.try(:search_consignment_by_number, number)
  end

  def search_package_items_by_label(number)
    employed_by.try(:search_package_items_by_label, number)
  end

  def can_be_notified_for?(n_master_record)
    return true if system_privilege? || n_master_record.blank? 
    return false if privilege_group.blank?
    return true if privilege_group.notifiable_events.blank?
    privilege_group.notifiable_events.select { |ne| ne.notification_master_record_id == n_master_record.try(:id) }.present?
  end
  
  def currency_code
    @currency_code ||= shipx_customer.try(:currency_code).presence || employed_by.try(:currency_code).to_s
  end

  def customer_branches_as_auto_complete?
    return @customer_branches_as_auto_complete if @customer_branches_as_auto_complete_fetched
    @customer_branches_as_auto_complete_fetched = true
    @customer_branches_as_auto_complete = employed_by.primary_customers.count > 500
  end

  def find_primary_customer_facilities_like(term=nil, hold_check=false)
    return [] if term.to_s.length < 3
    if has_privilege?(:search_consignment_across_facilities)
       employed_by.primary_customer_facilities_like(term, hold_check)
    else
      subscribed_primary_customer_facilities_like(term, hold_check)
    end
  end

  def subscribed_primary_customer_facilities_like(str=nil, hold_check=false)
    return [] if str.blank? || str.size < 3
    query = Facility.where(inventory_facility_id: facility_ids)
    query = query.eager_load(:company)
    query = query.where('companies.name LIKE ? OR companies.code LIKE ? OR facilities.code like ? OR facilities.name like ? OR facilities.city like ?', "#{str}%","#{str}%", "#{str}%", "#{str}%", "#{str}%")
    query = hold_check ? query.preload(company: :holds) : query.preload(:company)
    primary_customer_ids = employed_by.primary_customer_ids
    query.select { |f| primary_customer_ids.include?(f.company_id) && (!hold_check || f.company.try(:holds).blank?) }
  end

  def subscribed_primary_customer_facilities(hold_check=false)
    query = Facility.where(inventory_facility_id: facility_ids)
    query = query.where(company_id: employed_by&.primary_customer_ids)
    query = query.eager_load(:company)
    query = query.preload(company: :holds) if hold_check
    primary_customer_ids = employed_by.primary_customer_ids
    query.select { |f| !hold_check || f.company.try(:holds).blank? }
  end

  def can_post_einvoice?(invoice)
    has_privilege?(:can_post_einvoice) && invoice.try(:can_post_einvoice?) && !invoice.is_equivalent_invoice?
  end

  def can_cancel_einvoice?(invoice)
    has_privilege?(:can_cancel_einvoice) && invoice.try(:can_post_einvoice?)
  end

  def last_password_change
    return @last_password_change if @last_password_change.present?
    return unless password_validator.present? && password_validator.save_password_history?
    @last_password_change = password_histories.order("id desc").limit(1).pluck(:created_at).last
  end

  def ui_notify_user?
    password_expire_date.present? && (password_validator.ui_password_change_notifaction_time.since >= password_expire_date)
  end

  def password_expire_date
    return @password_expire_date if @password_expire_date.present?
    @password_expire_date = [password_expiration_interval.present? && last_password_change.present? ? last_password_change.to_date + password_expiration_interval : nil, read_attribute(:password_expire_date)].compact.min
  end

  def dock_list
    facility.locations.select{ |l| l.dock_record.try(:status) != DockRecord::DOCK_IN && l.is_shipping_dock }.map{ |l| [l.name, l.id] }
  end

  def record_create_event(user = nil)
    generate_user_event({event_type: Event::CREATED, description: "New User created." })
  end

  def record_update_event(user = nil)
    return unless changes.present?
    generate_user_event({event_type: Event::UPDATED, description: "#{updated_fields.titleize} fields are updated." }) if !id_changed? && changed.present? && updated_fields.present?
  end

  def generate_user_event(attrs={}, user = nil)
    self.events.build(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("User", attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :reported_by => attrs[:reported_by].presence || nil,
                      :event_location_facility_id =>  user&.facility_id&.presence || updater&.facility_id.presence,
                      :event_location => user&.facility&.city_name&.presence,
                      :creator_id => user&.id.presence || self.updater_id,
                      :updater_id => user&.id.presence || self.updater_id,
                      :occurred_at => attrs[:occurred_at].presence || Time.current).save!
  end

  def updated_fields
    return nil if changed.blank?
    filter_fields = ["created_at", "updated_at", "creator_id", "updater_id", "current_sign_in_at", "current_sign_in_ip", "last_sign_in_at", "last_sign_in_ip", "logged_in_at", "current_user_token", "unsuccessful_login_attempts","sign_in_count"]
    fields = changed - filter_fields
    return nil if fields.blank?
    fields = fields.collect(&:capitalize).join(",")
    fields.length > fields[0..225].length ? fields[0..225] << ".." : fields
  end

  def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:name, :designation, :email, :mobile_number, :primary_facility_name,]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:name, :designation, :email, :mobile_number, :primary_facility_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def sms_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:name, :designation, :email, :mobile_number, :primary_facility_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def primary_facility_name
    primary_facility&.full_name
  end

  def service_provider_facilities(event=nil)
    if @service_provider_facilities.nil?
      @service_provider_facilities = employed_by.service_provider_facilities
    end
    @service_provider_facilities
  end

  def service_user_facilities(event=nil)
    if @service_user_facilities.nil?
      @service_user_facilities = employed_by.service_user_facilities
    end
    @service_user_facilities
  end

   def creator_company
    @creator_company ||= creator.try(:company)
  end

  def regenerate_and_send_otp
    otp = rand(100000..999999).to_s.rjust(6, '0')
    self.generated_at = Time.now
    self.otp_secret_key = otp
    save(validate: false)
  end

  def send_user_to_sso
    User.transaction do
      if AppRequestConcern.user_access_token.present?
        sso = SSOIntegration::UserApi.new(self, AppRequestConcern.user_access_token)
        # sso.transmit_new_user
        if SidekiqWorker.is_worker_active?(SSOTransmitNewUserWorker)
          Rails.logger.info("User---send_user_to_sso---SSOTransmitNewUserWorker---")
          SSOTransmitNewUserWorker.perform_async(self.id)
        else
          Rails.logger.info("User---send_user_to_sso---DelayedJob---")
          sso.send_later(:transmit_new_user)
        end
      else
        generate_user_event({event_type: Event::GENERAL, description:"Invalid/Blank SSO access token."})
      end
    end
  end

  protected

  def subscribed_provided_service_option_ids
    @subscribed_provided_service_option_ids ||= PickupCalendar.where(facility_id: facility_ids).includes(:calendar).select { |pc| pc.pickup_calendar_id.present? || pc.calendar.present? }.map(&:provided_service_option_id).uniq 
  end

  def subscribed_event_types
    return [] if system_privilege? || privilege_group.blank?
    @subscribed_event_types ||= privilege_group.event_types.includes(:event_master_record).presence || []
  end

  def system_privilege?
    privilege_group_id == SYSTEM_PRIVILEGE_GROUP_ID
  end

  def add_passwd_history
    return if password.blank? || is_generated_password?
    return unless password_validator.present? && password_validator.save_password_history?
    password_histories.build(crypted_password: self.crypted_password, salt: self.salt)
  end

  def encrypt_password
    return if password.blank? || is_generated_password?
    self.salt = Digest::SHA1.hexdigest("--#{Time.current.to_s}--#{login}--") if new_record? || salt.nil?
    self.crypted_password = encrypt(password)
    password_validator.present? && password_expiration_interval.present? ? update_password_expire_date : self.password_expire_date = nil
    self.generated_crypted_password = nil
    self.generated_password_date = nil
  end

  def password_required?
    crypted_password.blank? || password.present?
  end

  def password_expiration_interval
    #changes by developer saquib 
    password_validator.try(:password_expiration_interval).presence || Company.find(self.company_id).shipx_customer&.password_validator.try(:password_expiration_interval).presence
   # password_validator.try(:password_expiration_interval).presence || company&.shipx_customer&.password_validator.try(:password_expiration_interval).presence
  end

  def update_password_expire_date
    self.password_expire_date = Date.today + password_expiration_interval
  end

  def login_or_email_or_mobile_number_must_be_present
    errors.add(:base, "Login or Email or mobile number must be specified") if
    login.blank? && email.blank? && mobile_number.blank?
  end

  def mobile_number_format
    unless mobile_number.blank?
      prefix = '+' if country_code.blank?
      errors.add(:base, "Please enter the valid phone number") unless TranstechHelper.valid_for_country?([prefix, mobile_number.to_s].join, country_code)  
    end

    unless landline_number.blank?
      prefix = '+' if landline_country_code.blank?
      errors.add(:base, "Please enter the valid landline number") unless TranstechHelper.valid_for_country?([prefix, landline_number.to_s].join, landline_country_code)  
    end
  end

#  def validate_phone(number, type)
#    unless number.blank?
#      number.gsub!(/[-,\s,(,)]/,'')
#      number.gsub!(/^0|^\+91/,'')
#      if number =~ /\D+/
#        errors.add(:base, "Not a valid #{type} Number")
#      elsif number.length != NUMBER_OF_DIGITS_IN_A_PHONE_NUMBER
#        errors.add(:base, "#{type} Number must be a #{NUMBER_OF_DIGITS_IN_A_PHONE_NUMBER} digit number")
#      end
#    end
#  end

  def sanitize_mobile_and_email
    self.mobile_number = TranstechHelper.normalize_phone(mobile_number, false, country_code).presence || mobile_number.presence
    self.landline_number = TranstechHelper.normalize_phone(landline_number, false, landline_country_code).presence || landline_number.presence
    self.email = nil if email.blank? #uniq index on email supports multiple nulls (not multiple blanks)
  end

  def upcase_user_name
    self.name = name.upcase
  end

  def truncate_user_name
    return  if name.blank? || name.size < 40
    self.name = name[0..39]
  end

  def set_company_id
    logger.info "#################### creating new user #{name}"
    if self.company_id.blank? && self.facility.present?
      self.company_id = self.facility.company_id
    end
  end

  def add_primary_facility_to_facilities_if_not_present
    if self.facility_id.present? && self.facility_users.find_by_facility_id(self.facility_id).blank?
      fu = facility_users.build(:facility_id => self.facility_id)
    end
=begin
      if self.facility_users.map{|f| f.facility_id}.include?(self.facility_id) == false then
        fu = facility_users.build
        fu.facility_id = self.facility_id
      end
    end
=end
  end

  def ensure_not_primary_user_of_any_facility
    facilities_where_this_user_is_primary = facilities.select { |f| f.primary_user_id == self.id }
    if facilities_where_this_user_is_primary.present? && !company_destroy
      facility_names = facilities_where_this_user_is_primary.map{|f| f.name}
      num_offending_facilities = facility_names.size

      if (num_offending_facilities > 1) then
        branch_str = facility_names.first(num_offending_facilities-1).join{","} +" and #{facility_names.last} #{"branch".pluralize}"
      else
        branch_str = "#{facility_names.last} branch"
      end
      raise ShipxException.new("Primary contact of " + branch_str + " cannot be deleted!",self)
    end
    FacilityUser.delete_all(["user_id = ?",id])
  end

  def facility_ids_for_dashboard
    self.facility&.is_primary ? nil : facility_ids
  end

  def password_complexity
    return unless password.present?
    errors.add(:base, "Password does not meet required complexity") if password_validator.present? && !password_validator.new(password).valid?
  end

  def password_min_change_interval
    return unless password.present?
    return unless password_validator.present? && password_validator.save_password_history? && password_validator.password_minimum_change_interval.present?
    return unless last_password_change.present?
    errors.add(:base, "Password change is not allowed now") if  last_password_change > DateTime.now - password_validator.password_minimum_change_interval 
  end

  def password_history_check
    return unless password.present?
    return unless password_validator.present? && password_validator.save_password_history? && password_validator.password_history_count.present?
    password_histories.limit(password_validator.password_history_count).order("id desc").each do |password_history|
      if password_history.crypted_password ==  self.class.encrypt(self.password, password_history.salt)
        errors.add(:base, "Password is same as one of earlier passwords. Please choose a different password")
        break
      end
    end
  end

  def password_validator
    employed_by.try(:password_validator)
  end

  def self.search(query)
    where('name like ? or email like ? or login like ?', "%#{query}%", "%#{query}%", "%#{query}%")
  end

  #memoize :facility_ids_for_dashboard
end

# == Schema Information
#
# Table name: users
#
#  id                          :integer          not null, primary key
#  login                       :string(255)
#  email                       :string(255)
#  crypted_password            :string(40)
#  salt                        :string(40)
#  created_at                  :datetime
#  updated_at                  :datetime
#  remember_token              :string(255)
#  remember_token_expires_at   :datetime
#  name                        :string(40)
#  mobile_number               :string(20)
#  facility_id                 :integer
#  fax_number                  :string(20)
#  creator_id                  :integer
#  updater_id                  :integer
#  is_management               :boolean
#  designation                 :string(25)
#  filter                      :string(255)
#  notify_by_email             :boolean          default(FALSE)
#  notify_by_sms               :boolean          default(FALSE)
#  company_id                  :integer
#  api_key                     :string(60)
#  privilege_group_id          :integer
#  logged_in_at                :datetime
#  current_user_token          :string(255)
#  last_login_attempt          :datetime
#  unsuccessful_login_attempts :integer          default(0)
#  accepted_term_at            :datetime
#  is_disabled                 :boolean          default(FALSE)
#  disabled_at                 :datetime
#  last_sign_in_at             :datetime
#  reference_1                 :string(255)
#  vertical                    :string(255)
#  sign_in_count               :integer
#  current_sign_in_at          :datetime
#  current_sign_in_ip          :string(255)
#  last_sign_in_ip             :string(255)
#  password_expire_date        :datetime
#  landline_number             :string(20)
#  generated_crypted_password  :string(40)
#  generated_password_date     :datetime
#  disable_reason              :string(100)
#
# Indexes
#
#  index_users_on_api_key      (api_key)
#  index_users_on_company_id   (company_id)
#  index_users_on_email        (email)
#  index_users_on_facility_id  (facility_id)
#  index_users_on_login        (login)
#

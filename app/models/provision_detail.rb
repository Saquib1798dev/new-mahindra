class ProvisionDetail < ActiveRecord::Base
	include StateMethods
  REVENUE                = "RevenueProvisionDetail"
  COST                   = "CostProvisionDetail"
  CREATED                = 'created'
  REQUEST_FOR_REVISE     = 'request_for_revise'
  REQUEST_FOR_CORRECTION = 'request_for_correction'
  REQUEST_FOR_CLOSE      = 'request_for_close'
  CHARGE_COMPUTED        = 'charge_computed'
  IN_PROGRESS            = 'in_progress'
  SUBMITTED              = 'submitted'
  ETA_SUBMITTED          = 'eta_submitted'
  REVISED                = 'revised'
  CLOSED                 = 'closed'
  CANCELLED              = 'cancelled'
  ERRORED                = 'errored_out'
  SUBMIT_FAILED          = 'submit_failed'
  REVISE_FAILED          = 'revise_failed'
  ETA_FAILED             = 'eta_failed'
  REVENUE_PENDING        = 'revenue_pending'
  FAILED                 = [SUBMIT_FAILED, REVISE_FAILED, ETA_FAILED]
  STATUS_SEQUENCE_ARRAY  = [CREATED, REQUEST_FOR_CORRECTION, REQUEST_FOR_REVISE, REQUEST_FOR_CLOSE, CHARGE_COMPUTED, IN_PROGRESS, SUBMITTED, ETA_SUBMITTED, REVISED, CLOSED, CANCELLED, ERRORED, SUBMIT_FAILED, REVISE_FAILED, ETA_FAILED]
  INITIAL_STATUS         = [CREATED, REQUEST_FOR_CORRECTION, REQUEST_FOR_REVISE, REQUEST_FOR_CLOSE]
  COMPLETED_STATUS       = [SUBMITTED, ETA_SUBMITTED, REVISED, CLOSED, CANCELLED]
  REVISE_STATUS          = [REQUEST_FOR_CORRECTION, REQUEST_FOR_REVISE, REQUEST_FOR_CLOSE]
  VALID_STATUSES         = [CREATED, IN_PROGRESS, CHARGE_COMPUTED, SUBMITTED, ETA_SUBMITTED, REQUEST_FOR_REVISE, REQUEST_FOR_CLOSE, REVISED, CLOSED, CANCELLED, SUBMIT_FAILED, REVISE_FAILED, ETA_FAILED, REVENUE_PENDING]
  belongs_to  :provision_period
  belongs_to  :transport_order
  belongs_to  :contract
  belongs_to  :facility
  belongs_to  :internal_order
  # belongs_to  :facility_only_with_code_and_ref, :select => "facilities.id, facilities.code, facilities.facility_ref1", class_name: 'Facility', foreign_key: 'facility_id'
  # belongs_to  :internal_order_only_with_number, :select => "internal_orders.id, internal_orders.number", class_name: 'InternalOrder', foreign_key: 'internal_order_id'
  has_many    :cost_contributers, through: :transport_order
  has_many    :events, :as => :eventable, :dependent => :destroy
  #this is older code
  # has_many    :rejected_events, -> { where({eventable_type: 'ProvisionDetail', event_type: Event::REJECTED})}, :select => "events.id, events.event_type, events.description", class_name: 'Event', foreign_key: 'eventable_id'
  #newer code
  has_many :rejected_events, -> {
    joins(:events)  # Ensure proper join between ProvisionDetail and Event
    .where(eventable_type: 'ProvisionDetail', event_type: Event::REJECTED)
    .select('events.id, events.event_type, events.description')
  }, class_name: 'Event', foreign_key: 'eventable_id'
  
  before_validation  :set_status, on: :create
  before_validation  :set_provision_period_id, on: :create
  after_create       :provision_create_event
  before_update      :create_attributes_modified_event
  before_save        :update_total_charges
  validates_presence_of :provision_period_id, :transport_order_id, :provision_date, :status
  define_state_methods  STATUS_SEQUENCE_ARRAY, :status
  serialize :charges, Hash
  serialize :line_items, Array

  def post_data
    Rails.logger.info "SAPProvision post_data: provision detail.rb"
    ExtensionManager.call_extension(:provision_detail_post_data, participants, self)
    #send_provision in sap_provision_master
  end

  def service_provider
    @service_provider ||= provision_period.try(:company)
  end

  def completed?
    COMPLETED_STATUS.include?(status)
  end

  def failed?
    FAILED.include?(status)
  end

  def can_revise_provision?
    ![REQUEST_FOR_CORRECTION, REQUEST_FOR_REVISE, REQUEST_FOR_CLOSE, REVISED, CLOSED, CANCELLED].include?(status)
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :service_provider, :company_id => service_provider.try(:id)}
    end
  end

  def set_provision_period_id
    self.provision_period_id = transport_order.try(:shipx_customer).try(:find_or_create_provision_period_for, self.provision_date).try(:id)
  end

  def is_revenue?
    self.type == REVENUE
  end

  def is_cost?
    self.type == COST
  end

  def error_description
    failed? ? self.rejected_events&.reverse_order&.detect{|e| e.event_type == Event::REJECTED}&.description : ""
  end

  def react_data_json
    attrs = self.attributes.except("charges", "provision_period_id", "transport_order_id", "linked_detail_id", "contract_id", "created_at", "updated_at")
    attrs = attrs.merge({"internal_order_number" => internal_order_only_with_number&.number.presence || facility_only_with_code_and_ref&.facility_ref1, 
                         "facility_code" => facility_only_with_code_and_ref&.code, 
                         "error_message" => error_description })
  end

  def retrigger!
    return unless FAILED.include?(status)
    ProvisionDetail.transaction do
      self.update_attributes(status: status == ProvisionDetail::SUBMIT_FAILED ? ProvisionDetail::IN_PROGRESS : ProvisionDetail::REQUEST_FOR_REVISE)
      if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
        Rails.logger.info("ProvisionDetail---retrigger---ProvisionDetailPostDataWorker---")
        ProvisionDetailPostDataWorker
          .set(queue: 'provisionpost', wait_until: 2.minutes.from_now)
          .perform_async(self.id, self.class.name)
      else
        Rails.logger.info("ProvisionDetail---retrigger---DelayedJob---")
        self.send_later_with_options({queue: 'provisionpost', run_at: 2.minutes.since}, :post_data)
      end
    end
  end

  def close!
    self.update_attributes(status: ProvisionDetail::CLOSED)
  end

  def generate_provision_detail_event!(attrs={})
    self.events.create(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence || nil,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("ProvisionDetail", attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :reported_by => attrs[:reported_by].presence || nil, 
                      :creator_id => attrs[:creator].presence || nil,
                      :occurred_at => attrs[:occurred_at].presence || Time.current)
  end

	protected

	def set_status
    self.status = CREATED if self.status.blank?
    self.provision_date = Date.today if self.provision_date.blank?
	end


  def create_attributes_modified_event
    return nil if changed.blank?
    if status_changed?
      generate_provision_detail_event!({event_type: Event::UPDATED, description: "Provision #{status_change.try(:last).try(:humanize)}"})
    end
    # filter_fields = ["created_at", "updated_at", "status", "contract_id", "linked_detail_id", "charges"]
    # filter_fields << changes.map{|k,v| k if v.is_a?(Array) && v.compact.join.blank?}.compact.uniq
    # fields = changed - filter_fields.flatten
    # return nil if fields.blank?
    # fields = fields.collect(&:capitalize).join(",")
    # fields = fields.length > fields[0..225].length ? fields[0..225] << ".." : fields
    # generate_provision_detail_event!({description: "#{fields} fields are updated."})
  end

  def provision_create_event
    generate_provision_detail_event!({event_type: Event::CREATED})
  end

   def update_total_charges
    self.total_charges = self.charges.values.sum
  end

end

# == Schema Information
#
# Table name: provision_details
#
#  id                     :integer          not null, primary key
#  type                   :string(60)
#  status                 :string(30)
#  provision_period_id    :integer
#  contract_id            :integer
#  linked_detail_id       :integer
#  transport_order_id     :integer
#  transport_order_number :string(60)
#  charges                :text
#  transaction_date       :datetime
#  provision_date         :datetime
#  ref1                   :string(255)
#  ref2                   :string(255)
#  ref3                   :string(255)
#  ref4                   :string(255)
#  ref5                   :string(255)
#  ref6                   :string(255)
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  facility_id            :integer
#  internal_order_id      :integer
#  is_active              :boolean          default(TRUE)
#  ref7                   :string(255)
#  ref8                   :string(255)
#  ref9                   :string(255)
#  line_items             :text
#  internal_order_number  :integer
#
# Indexes
#
#  index_provision_details_on_contract_id          (contract_id)
#  index_provision_details_on_facility_id          (facility_id)
#  index_provision_details_on_provision_period_id  (provision_period_id)
#  index_provision_details_on_transport_order_id   (transport_order_id)
#  index_provision_details_on_type_and_status      (type,status)
#
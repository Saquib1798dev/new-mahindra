class ProvisionHeader < ActiveRecord::Base
	include StateMethods
	
	CREATED     = 'created'
  REQUESTED   = 'requested'
  BATCHING    = 'batching'
  IN_PROGRESS = 'in_progress' 
  UPLOADING   = 'uploading'
  SUBMITTED   = 'submitted'
  BATCH_SIZE  = 399
  STATUS_SEQUENCE_ARRAY = [CREATED, REQUESTED, BATCHING, IN_PROGRESS, UPLOADING, SUBMITTED]
  TYPE1 = "Type1"
  TYPE2 = "Type2"
  DOC_TYPES = [TYPE1, TYPE2]

  belongs_to  :provision_period
  has_many    :provision_details, dependent: :destroy
  has_many    :batch_headers,     dependent: :destroy
  has_many    :revenue_batches,   through: :provision_details
  has_many    :cost_batches,      through: :provision_details
  validates_presence_of :provision_period_id, :status
  define_state_methods STATUS_SEQUENCE_ARRAY, :status
  has_many   :events, :as => :eventable, :dependent => :destroy
  after_save :create_uploading_event, if: Proc.new {|ph| ph.status_previously_changed? && ph.status == ProvisionHeader::UPLOADING }

  def create_event(attrs, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name("ProvisionHeader", event_type).try(:id)
    return false if emr_id.blank?
    self.events.create(:creator_id => attrs[:creator_id].presence || self.creator_id,
                       :updater_id => attrs[:updater_id].presence || self.updater_id,
                       :event_type => event_type,
                       :event_master_record_id => emr_id,
                       :occurred_at => attrs[:occurred_at].presence || Time.now,
                       :reported_by => attrs[:reported_by],
                       :event_location => attrs[:event_location],
                       :description => attrs[:description])
  end

  def create_uploading_event
    attrs = {description: "Provision Header Uploading", 
             occurred_at: Time.now}
    create_event(attrs, Event::UPLOADING)
  end

  def service_provider_facilities(event=nil)
    [[], [], [shipx_customer&.primary_facility], [event.try(:event_location_facility_for, [shipx_customer&.id])]]
  end

  def customer_facilities(event=nil)
    [[], [], [], []]
  end

  def shipx_customer
    @shipx_customer ||= provision_period.try(:company)
  end

  def extended_post_data
    self.update_attributes!(status: REQUESTED)
    ExtensionManager.call_extension(:provision_header_extended_post_data, participants, provision_header: self)
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :company, :company_id => shipx_customer.try(:id)}
    end
  end

  def post_data
    Rails.logger.info "SAPProvision : ProvisionHeader"
    ProvisionHeader.transaction do
      self.update_attributes!(status: BATCHING)
      create_batches_for_details
      self.update_attributes!(status: IN_PROGRESS)
      provision_details.map(&:set_charges!)
      self.update_attributes!(status: UPLOADING)
      batch_headers.each do |bh|
        if SidekiqWorker.is_worker_active?(PostDataFromBatchHeaderWorker)
          Rails.logger.info("ProvisionHeader---post_data---PostDataFromBatchHeaderWorker---")
          PostDataFromBatchHeaderWorker.perform_async(bh.id)
        else
          Rails.logger.info("ProvisionHeader---post_data---DelayedJob---")
          bh.send_later(:post_data)
        end
      end      
    end
  end

  def print_xml(event=nil)
    return @print_xml if @print_xml.present?
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('logo', shipx_customer.try(:logo))
      op[:builder].tag!('logo-small', shipx_customer.try(:logo, :small))
      op[:builder].tag!('service-provider-address-text',shipx_customer.try(:address_text))
      op[:builder].tag!('provision-header-id', self.id) 
      op[:builder].tag!('start-date', provision_period.try(:start_date)) 
      op[:builder].tag!('end-date', provision_period.try(:end_date))
    end
    
    @print_xml =  to_xml(skip_instruct: true, only: {}, methods: [], procs: [_proc], root: 'provision_header')
  end

  def sms_xml(event=nil)
    print_xml
  end

  def email_xml(event=nil)
    print_xml
  end

  def shipx_message_xml(event=nil)
    print_xml
  end
  
  def offline_post_data
    ProvisionHeader.transaction do
      update_attributes!({status: REQUESTED})
      if SidekiqWorker.is_worker_active?(PostDataFromProvisionHeaderWorker)
        Rails.logger.info("ProvisionHeader---offline_post_data---PostDataFromProvisionHeaderWorker---")
        PostDataFromProvisionHeaderWorker.perform_async(self.id)
      else
        Rails.logger.info("ProvisionHeader---offline_post_data---DelayedJob---")
        self.send_later(:post_data)
      end
    end
  end

  def total_revenue_charge
    self.provision_details.sum(:total_revenue).to_f
  end

  def total_cost_charge
    self.provision_details.sum(:total_cost).to_f
  end

  protected

  def create_batches_for_details
    ProvisionDetail.transaction do
      provision_details.find_in_batches(batch_size: BATCH_SIZE) do |batch_pds|
        r_batch, c_batch = find_or_create_batches_for(batch_pds)
        if r_batch.present? && c_batch.present?
          batch_pds.map{|pd| pd.update_attributes!(revenue_batch_id: r_batch.id, cost_batch_id: c_batch.id, status: ProvisionDetail::BATCHED) }
          true
        else
          false
        end
      end
    end
  end

  def find_or_create_batches_for(batch_pds=[])
    r_batch, c_batch = nil, nil
    BatchHeader.transaction do
      r_batch = batch_pds.detect{|pd| pd.revenue_batch.present? }.try(:revenue_batch).presence || RevenueBatchHeader.create(status: BatchHeader::CREATED, provision_header_id: id)
      c_batch = batch_pds.detect{|pd| pd.cost_batch.present? }.try(:cost_batch).presence || CostBatchHeader.create(status: BatchHeader::CREATED, provision_header_id: id)
    end
    return r_batch, c_batch
  end

end

# == Schema Information
#
# Table name: provision_headers
#
#  id                  :integer          not null, primary key
#  type                :string(60)
#  provision_period_id :integer
#  status              :string(60)
#  submitted_at        :datetime
#  submitted_by        :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  creator_id          :integer
#  updater_id          :integer
#  provision_date      :datetime
#  doc_date            :datetime
#  doc_type            :string(40)
#  ref1                :string(255)
#  ref2                :string(255)
#  ref3                :string(255)
#
# Indexes
#
#  index_provision_headers_on_status                        (status)
#  index_provision_headers_on_type_and_provision_period_id  (type,provision_period_id)
#

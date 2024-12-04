class Pod < ActiveRecord::Base
  # attr_accessible :title, :body
  include Notifiable
  include Xmlable
  belongs_to :lr
  belongs_to :facility
  belongs_to :company
  belongs_to :expected_branch, class_name: 'Facility'
  belongs_to :pod_branch, class_name: 'Facility'
  belongs_to :current_branch, class_name: 'Facility'
  belongs_to :customer, class_name: 'Company'
  has_one :internal_consignment_pod, dependent: :destroy
  has_many :events,      as: :eventable,  dependent: :destroy
  has_many     :analytics_jobs,            as: :entity, :dependent => :destroy
  has_many    :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy
  has_many     :message_details,           :as => :messageable

  after_save    :trigger_analytics_job
  after_destroy :create_delete_analytics_job

  INITIAL                  = 'initial'
  RECEIVED                 = 'received'
  IN_TRANSIT               = 'in_transit'
  RECEIVED_BY_COMMERCIAL   = 'received_by_commercial'
  CLOSED                   = 'closed'

  scope :status_query, -> (status) {where('status = ?', status )}
  scope :less_than_min_days, -> { where('pods.created_at BETWEEN ? AND ?', Date.today-Rails.application.config.default_minimum_pod_date, Date.today+1)}
  scope :less_than_max_days, -> {where('pods.created_at BETWEEN ? AND ?', Date.today-Rails.application.config.default_maximum_pod_date, Date.today-Rails.application.config.default_minimum_pod_date)}
  scope :greater_than_max_days,-> { where('pods.created_at < ?', Date.today-Rails.application.config.default_maximum_pod_date)}

  def trigger_analytics_job
    return unless Rails.application.config.analytics_enabled && needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: 'Pod')
    @analytics_job_triggered = true
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?) &&  [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities)].flatten.compact.include?("Pod")
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?) && [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities_for_delete)].flatten.compact.include?("Pod")
    AnalyticsJob.create(entity_id:self.id, entity_type: self.class.name, shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'Pod')
  end

 def fetch_description_pod(status)
  case status
    when Pod::INITIAL
      "To be Received"
    when Pod::RECEIVED
      "Received"
    when Pod::IN_TRANSIT
      "Dispatched"
    when Pod::RECEIVED_BY_COMMERCIAL
      "Received By Commercial"
    when Pod::CLOSED
      "Closed"
    when Event::UNCLEAN_POD
    "Unclean Pod"
  end

 end

 def shipx_reference
  lr&.number
 end

  def closed?
    self.status == CLOSED
  end

  def not_received?
    self.status == INITIAL
  end


 def branch_facility_name(facility_id)
    return nil if facility_id.blank?
    Facility.find_by_id(facility_id).try(:name)
 end

 def get_customer
  Company.find(self.customer_id).try(:name)
 end

  def shipx_customer
    lr.shipx_customer
  end

  [:id, :name].each{|prop| define_method("shipx_customer_#{prop}") {shipx_customer&.send(prop) } }

  [:expected_branch, :pod_branch, :current_branch, :customer].each do |rel|
    ["name", "code"].each do |prop|
      define_method("#{rel}_#{prop}") { send(rel)&.send(prop.to_sym) }
    end
  end

  [:number, :status].each{|prop| define_method("lr_#{prop}") {lr&.send(prop) } }

  ['pod', 'epod'].each do |rel|
    define_method("#{rel}_attached_by") {lr&.send("#{rel}_attached_by")}
    [:name, :id, :code].each do |attr|
      define_method("#{rel}_attached_by_company_#{attr}") { lr&.send("#{rel}_attached_by_company_#{attr}".to_sym) }
    end
  end

  def service_provider_facilities(event =nil)
    lr.service_provider_facilities(event)
  end

  def customer_facilities(event =nil)
    return lr.customer_facilities(event) if lr.respond_to?(:customer_facilities)
    [[],[],[],[]]
  end

  def all_facilities
    self.lr&.all_facilities
  end

  def delivery_ba_name
    lr&.delivery_ba_name
  end

  def shipper_id
    lr&.shipper_id
  end

  def service_provider_id
    lr.service_provider_id
  end

  def shipper
    lr&.shipper
  end

  def service_provider
    lr&.service_provider
  end


# Below 2 methods should be replaced by relationships. Currently there is bug
# in relationship where it says only has_one internal_consigment_pods instead
# of has_many

  def all_internal_consignment_pods
    InternalConsignmentPod.where(pod_id: id).sort_by(&:lr_id)
  end

  def all_internal_consignments
    all_internal_consignment_pods.map(&:lr)
  end

  def internal_lr_id(n)
    all_internal_consignment_pods[n-1]&.lr_id
  end

  def internal_lr_number(n)
    all_internal_consignments[n-1]&.number
  end

  def print_xml(event=nil)
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('lr-number', lr.try(:number))
    end
    methods = [:pod_notes]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'pod', include: { } )
  end

  def sms_xml(event=nil)
    print_xml(event)
  end

  def email_xml(event=nil)
    print_xml(event)
  end

  def shipx_message_xml(event=nil)
    print_xml(event)
  end

end

# == Schema Information
#
# Table name: pods
#
#  id                          :integer          not null, primary key
#  lr_id                       :integer
#  clean_pod                   :boolean
#  status                      :string(255)
#  expected_branch_id          :integer
#  pod_branch_id               :integer
#  customer_id                 :integer
#  creator_id                  :integer
#  updater_id                  :integer
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  pod_notes                   :text
#  received_at_branch_date     :datetime
#  dispatched_date             :datetime
#  received_by_commercial_date :datetime
#  closed_date                 :datetime
#  current_branch_id           :integer
#

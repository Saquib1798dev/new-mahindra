class SavedReport < ActiveRecord::Base
  NONE     = 'none'
  DAILY    = 'daily'
  WEEKLY   = 'weekly'
  CUSTOM   = 'custom'
  
  BASE_REPORTS = [ {:name => 'Shipment and Delivery Detail Report',
                    :action => 'delivery_report_form',
                    :permission => :shipment_and_delivery_detail_report },
                  {:name => 'Delivery Summary Report',
                    :action => 'delivery_summary_report_form',
                    :permission => :delivery_summary_report },
                  {:name => 'Shipment Summary Report',
                    :action => 'shipment_summary_report_form',
                    :permission => :shipment_summary_report },
                  {:name => 'Secondary Lr/Challan Report',
                    :action => 'secondary_lr_or_challan_report_form',
                    :permission => :secondary_lr_or_challan_report },
                  {:name => 'Procurement Efficiency Report',
                    :action => 'proc_efficiency_report_form',
                    :permission => :procurement_efficiency_report },
                  {:name => 'Request Status Report',
                    :action => 'request_status_report_form',
                    :permission => :request_status_report },
                  {:name => 'Monthly Target Report',
                    :action => 'monthly_target_report_form',
                    :permission => :monthly_target_report },
                  {:name => 'Inventory Report',
                    :action => 'inventory_report_form',
                    :permission => :inventory_report },
                  {:name => 'Inventory Audit Report',
                    :action => 'inventory_audit_report_form',
                    :permission => :inventory_audit_report },
                  {:name => 'Space Utilization Report',
                    :action => 'empty_locations_report_form',
                    :permission => :empty_locations_report },
                  {:name => 'Consignment Status Report',
                    :action => 'consignment_status_report_form',
                    :permission => :consignment_status_report },
                  {:name => 'Consignment Events Report',
                    :action => 'consignment_events_report_form',
                    :permission => :consignment_events_report },
                  {:name => 'Service Provider Delivery Performance Report',
                    :action => 'service_provider_delivery_performance_report_form',
                    :permission => :service_provider_delivery_performance_report },
                  {:name => 'Customer Delivery Performance Report',
                    :action => 'customer_delivery_performance_report_form',
                    :permission => :customer_delivery_performance_report },
                  {:name => 'Trip Schedule Performance Report (old)',
                    :action => 'trip_schedule_performance_report_form',
                    :permission => :trip_schedule_performance_report },
                  {:name => 'Trip Schedule Performance Report',
                    :action => 'trip_schedule_performance_report_enhanced_form',
                    :permission => :trip_schedule_performance_report },
                  {:name => 'Customer Report',
                    :action => 'secondary_customer_report_form',
                    :permission => :secondary_customer_report },
                  {:name => 'Service Lane Report',
                    :action => 'service_lane_report_form',
                    :permission => :service_lane_report },
                  {:name => 'City Report',
                    :action => 'city_report_form',
                    :permission => :city_report },
                  {:name => 'Freight Contract Report',
                    :action => 'freight_contract_report_form',
                    :permission => :freight_contract_report },
                  {:name => 'Consignment Monitoring Report',
                    :action => 'consignment_monitoring_report_form',
                    :permission => :consignment_monitoring_report },
                  {:name => 'Zero Freight Charge Report',
                    :action => 'zero_freight_charge_report_form',
                    :permission => :zero_freight_charge_report },
                  {:name => 'RFP Report',
                    :action => 'rfp_report_form',
                    :permission => :rfp_report },
                  {:name => 'Delivery Delay Analysis Report',
                    :action => 'delivery_delay_analysis_report_form',
                    :permission => :delivery_delay_analysis_report },
                  {:name => 'Request Status Report',
                    :action => 'request_status_report_form',
                    :permission => :request_status_report },
                  {:name => 'Freight Invoice Monitoring Report',
                    :action => 'freight_invoice_monitoring_report_form',
                    :permission => :freight_invoice_monitoring_report },
                  {:name => 'Vehicle Utilization Report',
                    :action => 'vehicle_utilization_report_form',
                    :permission => :vehicle_utilization_report },
                  {:name => 'Vehicle Or Driver Performance Report',
                    :action => 'vehicle_or_driver_performance_report_form',
                    :permission => :vehicle_or_driver_performance_report },
                  {:name => 'Temperature Compliance Report',
                    :action => 'temperature_compliance_report_form',
                    :permission => :temperature_compliance_report },
                  {:name => 'Freight Invoice Report',
                    :action => 'freight_invoice_report_form',
                    :permission => :freight_invoice_report },
                  {:name => 'Revenue Report',
                    :action => 'revenue_report_form',
                    :permission => :revenue_report },
                  {:name => 'Trip Monitoring Report',
                    :action => 'trip_monitoring_report_form',
                    :permission => :trip_monitoring_report },
                  {:name => 'Vehicle Time Utilization Report',
                    :action => 'vehicle_time_utilization_report_form',
                    :permission => :vehicle_time_utilization_report},
                  {:name => 'Consignment Content Report',
                    :action => 'consignment_content_report_form',
                    :permission => :consignment_content_report },
                  {:name => 'Vehicle Distance Utilization Report',
                    :action => 'vehicle_distance_utilization_report_form',
                    :permission => :vehicle_distance_utilization_report },
                  {:name => 'Vehicle P&L Report',
                    :action => 'vehicle_pl_report_form',
                    :permission => :vehicle_pl_report},
                  {:name => 'P&L Report',
                    :action => 'pl_report_form',
                    :permission => :pl_report},
                  {:name => 'Eway Bill Report',
                    :action => 'eway_bill_report_form',
                    :permission => :eway_bill_report },
                  {:name => 'Facility Pair Distance Report',
                    :action => 'facility_pair_distance_report_form',
                    :permission => :facility_pair_distance_report},
                  {:name => 'Vehicle Placement Report',
                    :action => 'indent_status_report_form',
                    :permission => :indent_status_report },
                  {:name => 'Operator Logout Report',
                    :action => 'operator_logout_report_form',
                    :permission => :ct_operator_logout_report },
                  {:name => 'Service Order Report',
                    :action => 'service_order_report_form',
                    :permission => :service_order_report }]

  #add shipper_report here and BASE REPORT also
  SHIPPER_BASE_REPORTS =[ {:name => 'Request Status Report',
                            :action => 'request_status_report_form',
                            :permission => :request_status_report },
                          {:name => 'Vehicle Placement Report',
                            :action => 'indent_status_report_form',
                            :permission => :indent_status_report },
                          {:name => 'Consignment Status Report',
                            :action => 'consignment_status_report_form',
                            :permission => :consignment_status_report },
                          {:name => 'Service Provider Delivery Performance Report',
                            :action => 'service_provider_delivery_performance_report_form',
                            :permission => :service_provider_delivery_performance_report }]

  belongs_to             :creator_company, :class_name => 'Company'
  belongs_to             :privilege_group
  has_many               :saved_report_statistics
  serialize              :privilege_group_list, Array
  serialize              :subscribed_users_list, Array
  serialize              :additional_emails, Array

  validate               :validate_each_additional_email, :if => Proc.new { |sr| sr.additional_emails.present?  }
  validate               :is_user_or_additional_eamil_is_blank?, :if => Proc.new { |sr| sr.periodicity.present? && sr.periodicity.downcase != "none" }
  validate               :validate_periodicity_for_report_execution, :if => Proc.new { |sr| sr.periodicity.present? && sr.periodicity_changed? }
  before_validation      :cleanup_report_template
  validates_presence_of  :name, :referer
  validates_presence_of  :report_template, :message => "^Report template can't be blank"
  #validates_inclusion_of :periodicity, in: [NONE, DAILY, WEEKLY, CUSTOM]
  validates_inclusion_of :base_report_name, in: BASE_REPORTS.map { |h| h[:name] }

  serialize :send_to, Array

  def self.base_reports
    BASE_REPORTS
  end

   def self.shipper_base_reports
    SHIPPER_BASE_REPORTS
  end

  def controller
    if @controller.blank?
      @controller, @action = referer.split('#') if referer.present?
    end
    @controller
  end

  def self.periodicity_for_report_execution(company_id)
    list = CategoryCode.list_for(CategoryCode::REPORT_PERIODICITY, true, company_id)
    list.delete(['Select', nil])
    list.sort_by(&:last)
  end

  def is_user_or_additional_eamil_is_blank?
    errors.add(:base, "Recipient Users or Additional Recipients cant be blank")  if self.additional_emails.reject(&:empty?).blank? && self.send_to.reject(&:empty?).blank?
  end

  def validate_each_additional_email
    invalid_emails = ""
    self.additional_emails.each do |e|
      unless e =~ /^[A-Z0-9._%-]+@([A-Z0-9-]+\.)+[A-Z]{2,4}$/i
        invalid_emails = invalid_emails + e+","
      end
    end
    errors.add(:base, "#{invalid_emails} not valid emails")  if invalid_emails.present? 
  end

  def validate_periodicity_for_report_execution
    errors.add(:base, "Invalid Periodicity") if read_attribute(:periodicity).present? && SavedReport.periodicity_for_report_execution(creator_company_id).detect{|_rec| _rec.first.present? && _rec.first == read_attribute(:periodicity)}.blank?
  end

  def action
    if @action.blank?
      @controller, @action = referer.split('#') if referer.present?
    end
    @action
  end

  alias edit_action action

  def run_action
    if @action.blank?
      @controller, @action = referer.split('#') if referer.present?
    end
    @run_action = @action.sub("_form", "")
  end

  def execute(user)
    form_model = action.camelize.constantize
    executor_model = run_action.camelize.constantize
    if form_model == executor_model
      form_model.new(ActiveSupport::JSON.decode(report_template).merge({'report_format'=> CSV_FORMAT}), user)
    else
      form = form_model.new(ActiveSupport::JSON.decode(report_template))
      executor_model.new(form.attributes.merge({'report_format'=> CSV_FORMAT}), user)
    end
  end

  def self.public_reports_for(user)
    company_id = user.employed_by_id
    my_public_reports = [] + user.saved_reports.select{|sr| sr.is_public == true}
    other_public_reports = SavedReport.where(:creator_company_id => company_id, :is_public => true, :creator_id => user.id)
    my_public_reports + other_public_reports
  end

  def self.private_reports_for(user)
    my_private_reports = [] + user.saved_reports.select{|sr| sr.is_public == false}
  end

  def shared_with_privilege_groups
    self.privilege_group_list.map { |p| PrivilegeGroup.find_by_id(p) }.compact
  end

  def shared_with_users
    self.subscribed_users_list.map { |u| User.find_by_id(u) }.compact
  end

  def permission_string
    BASE_REPORTS.detect { |hash| hash[:name] == base_report_name }.try(:[], :permission) || :no_saved_report_permission
  end

  def html?
    ActiveSupport::JSON.decode(report_template)["report_format"] == HTML_FORMAT
  end

  def csv?
    ActiveSupport::JSON.decode(report_template)["report_format"] == CSV_FORMAT
  end

  def cleanup_report_template
    return unless report_template.present?
    rt = ActiveSupport::JSON.decode(report_template)
    return unless rt.try(:[], "selected_columns").present?
    rt["selected_columns"] = rt["selected_columns"].select(&:present?)
    self.report_template = ActiveSupport::JSON.encode(rt)
  end
end

# == Schema Information
#
# Table name: saved_reports
#
#  id                    :integer          not null, primary key
#  name                  :string(40)
#  referer               :string(80)
#  base_report_name      :string(80)
#  report_template       :text
#  creator_company_id    :integer
#  is_public             :boolean
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#  privilege_group_id    :integer
#  periodicity           :string(255)      default("none")
#  send_to               :string(2048)     default("--- []\n")
#  privilege_group_list  :string(255)      default("--- []\n")
#  subscribed_users_list :string(255)      default("--- []\n")
#  priority              :integer          default(100)
#  additional_emails     :string(2048)     default("--- []\n")
#
# Indexes
#
#  index_saved_reports_on_creator_company_id_and_is_public  (creator_company_id,is_public)
#  index_saved_reports_on_creator_id                        (creator_id)
#

class TransportOrderCostRevenue < ActiveRecord::Base

  belongs_to   :cost_contributer, class_name: 'TransportOrder', foreign_key: :cost_contributer_id
  belongs_to   :revenue_contributer, class_name: 'TransportOrder', foreign_key: :revenue_contributer_id
  belongs_to   :cost_service_provider, class_name: 'Company', foreign_key: :cost_service_provider_id
  belongs_to   :revenue_service_provider, class_name: 'Company', foreign_key: :revenue_service_provider_id
  belongs_to   :shipper,  :class_name => 'Company'
  has_many     :analytics_jobs,            as: :entity, :dependent => :destroy

  after_save    :trigger_analytics_job
  after_destroy :create_delete_analytics_job

  def trigger_analytics_job
    return unless Rails.application.config.analytics_enabled && needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: 'TransportOrderCostRevenue')
    @analytics_job_triggered = true
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?) &&  [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities)].flatten.compact.include?("TransportOrderCostRevenue")
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?) && [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities_for_delete)].flatten.compact.include?("TransportOrderCostRevenue")
    AnalyticsJob.create(entity_id:self.id, entity_type: self.class.name, shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'TransportOrderCostRevenue')
  end


  def shipx_customer
    return @shipx_customer if @shipx_customer.present?
    @shipx_customer =  revenue_contributer.shipx_customer
  end

  [:cost_contributer, :revenue_contributer].each do |rel|
    [:type, :number].each do |prop|
      define_method("#{rel}_#{prop}") {send(rel).respond_to?(prop) ? send(rel)&.send(prop) : nil }
    end
  end

  [:id, :name].each{|prop| define_method("shipx_customer_#{prop}") {shipx_customer&.send(prop) } }

  [:shipper, :revenue_service_provider, :cost_service_provider].each do |rel|
    ["name", "code"].each do |prop|
      define_method("#{rel}_#{prop}") { send(rel)&.send(prop.to_sym) }
    end
  end

  def freight_charge_cost
  	return 0.0 if cost_percentage.blank? || cost_contributer.canceled?
  	((cost_contributer.try(:freight_charge).to_f * cost_percentage.to_f )/ 100).to_f.round(2)
  end

  def other_charge_cost
  	return 0.0 if cost_percentage.blank? || cost_contributer.canceled?
  	((cost_contributer.try(:other_charge).to_f * cost_percentage.to_f )/ 100).to_f.round(2)
  end

  def total_invoice_amount_cost
  	return 0.0 if cost_percentage.blank? || cost_contributer.canceled?
  	((cost_contributer.try(:total_invoice_amount).to_f * cost_percentage.to_f )/ 100).to_f.round(2)
  end

  def cost_charges
    return {} if cost_percentage.blank? || cost_contributer.canceled?
    _charges = cost_contributer.charges
    _charges.inject({}) { |h, (k, v)| h[k] = ((v.to_f * cost_percentage.to_f )/ 100).to_f.round(2); h }
  end

  def lane_type
    case
    when is_delivery
      "Delivery"
    when is_line_haul
      "Line Haul"
    when is_pickup
      "PickUp"
    when is_feeder
      "Feeder"
    when is_service
      "Service"
    else
      ""
    end
  end

end

# == Schema Information
#
# Table name: transport_order_cost_revenues
#
#  id                          :integer          not null, primary key
#  cost_contributer_id         :integer
#  cost_service_provider_id    :integer
#  cost_percentage             :decimal(12, 3)
#  shipper_id                  :integer
#  revenue_contributer_id      :integer
#  revenue_service_provider_id :integer
#  revenue_percentage          :decimal(12, 3)
#  is_pickup                   :boolean
#  is_line_haul                :boolean
#  is_delivery                 :boolean
#  created_at                  :datetime
#  updated_at                  :datetime
#  is_feeder                   :boolean
#  is_service                  :boolean
#

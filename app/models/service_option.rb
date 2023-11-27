class ServiceOption < ActiveRecord::Base
  belongs_to            :service
  has_many              :provided_service_options
  has_many              :lane_services
  validates_presence_of :name

  def is_full_load_service?
    service&.is_full_load
  end

  def is_part_load_service?
    service.try(:is_partial_load?)
  end

  def is_hub_and_spoke?
    service&.is_hub_and_spoke?
  end

  def full_name
    service.try(:name).to_s + "-" + name.to_s
  end

  def lane_services_for(company_id)
    lane_services.select do |ls|
      lane = ls.lane
      lane && !lane.customer_lane? && lane.service_provider_id == company_id
    end.uniq
  end

  def lane_services_list_for(company_id)
    lane_services_for(company_id).map { |ls| [ls.lane_service_name, ls.id] }
  end

  def provided_service_option_for(service_provider_id)
    provided_service_options.detect{|pso| pso.try(:service_provider_id) == service_provider_id}
  end

  def self.list
    @list ||= all.sort_by(&:full_name).map {|t| [t.full_name, t.id] }
  end

  def self.list_for_transportation
    @list_for_transportation ||= all.select { |x| x.service.try(:transportation_service?) }.sort_by(&:full_name).map {|t| [t.full_name, t.id] }
  end

  def normal?
    name.to_s.downcase == "normal"
  end

  def self.all_service_option_list(attrs)
    company = attrs[:current_user].employed_by if attrs.present? && attrs[:current_user].present?
    if company.present? && !company.tt?
      ProvidedServiceOption.joins(:provided_service).where("provided_services.service_provider_id in (?)", company.vendor_ids).preload(service_option: :service). map(&:service_option).compact.uniq.map{ |f| [f.full_name, f.full_name] }.unshift(['Select Service', nil])
    else
      ServiceOption.preload(:service).all.map{ |f| [f.full_name, f.full_name] }.unshift(['Select Service', nil])
    end
  end

end

# == Schema Information
#
# Table name: service_options
#
#  id         :integer          not null, primary key
#  service_id :integer
#  name       :string(255)
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_service_options_on_service_id  (service_id)
#

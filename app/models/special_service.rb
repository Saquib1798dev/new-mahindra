class SpecialService < ActiveRecord::Base
  validates_presence_of   :name, :service_id, :charge_type
  validates_uniqueness_of :name, :scope => :service_id
  belongs_to  :service
  COD_SPECIAL_SERVICE = "COD"

  def service_name
    @service_name ||= service.try(:name)
  end

  def full_name
    "#{service_name}-#{name}"
  end

  def display_charge_type
    RatingRule.charge_type_descriptions[charge_type.to_s]
  end

  private

  def self.list_by_pso(pso_id=nil)
    all_ss = pso_id.nil? ? self.includes(:service).all : ProvidedServiceOption.where(id: pso_id).
             includes(service_option: {service: :special_services}).map(&:service).map(&:special_services).flatten
    all_ss.collect { |s| [s.name, s.id] }
  end

end

# == Schema Information
#
# Table name: special_services
#
#  id          :integer          not null, primary key
#  name        :string(255)
#  service_id  :integer
#  charge_type :string(255)
#  creator_id  :integer
#  updater_id  :integer
#  created_at  :datetime
#  updated_at  :datetime
#

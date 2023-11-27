# == Schema Information
#
# Table name: provided_services
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  service_id          :integer
#  min_units           :decimal(12, 3)
#  max_units           :decimal(12, 3)
#  created_at          :datetime
#  updated_at          :datetime
#  uom                 :string(20)
#  outsourced          :boolean          default(FALSE)
#  service_tax_exempt  :boolean          default(FALSE)
#
# Indexes
#
#  index_provided_services_on_service_provider_id  (service_provider_id)
#

module ProvidedServicesHelper

  def service_annotations(provided_service)
    @service_annotations = {} unless @service_annotations

    return @service_annotations[provided_service.id] if @service_annotations[provided_service.id]


    @service_annotations[provided_service.id] = [] 

    if provided_service.outsourced == true 
      @service_annotations[provided_service.id] << "Outsourced" 
    end
    if provided_service.service_tax_exempt == true
      @service_annotations[provided_service.id] << "Tax Exempt"
    end
    return @service_annotations[provided_service.id]
  end
end

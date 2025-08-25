# class MLLEwayBill
#   def check_eway_bill_required(params)
#     ci = params[:ci]
#     services = ["HNS-Air-Normal", "HNS-Premium", "HNS-FTL", "HNS-Normal"]
#     Rails.logger.info "MLLEwayBill: lr_id: #{ci.lr_id}, invoice_value: #{ci.invoice_value}. eway_bill_number: #{ci.eway_bill_number}"
#     return false unless services.include?(ci.try(:lr).try(:provided_service_option).try(:name)) #Eway bill is required only for MLLN
#     ci.eway_bill_number.present? || ci.invoice_value.to_f > 50000 #Eway bill is not required if invoice amount is less than 50000. Unless there is already eway bill entered
#   end
# end

class MLLEwayBill
  def check_eway_bill_required(params)
    ci = params[:ci]
    @lr = ci.lr
    services = ["HNS-Air-Normal", "HNS-Premium", "HNS-FTL", "HNS-Normal" ,"PTL-Outsourced"]
    #services += ["FTL-Normal", "FTL-Premium", "FTL-Network", "FTL-Supply-Normal", "FTL-VehicleHire"] if @lr.shipper_id == 98594
    services += ["FTL-Normal", "FTL-Premium", "FTL-Network", "FTL-Supply-Normal", "FTL-VehicleHire"] 
    #if @lr.shipper_id.in?(98594, 86, 12801, 53517, 57045, 36777)
    Rails.logger.info "MLLEwayBill: lr_id: #{ci.lr_id}, invoice_value: #{ci.invoice_value}. eway_bill_number: #{ci.eway_bill_number}"
    return false unless services.include?(ci.try(:lr).try(:provided_service_option).try(:name)) #Eway bill is required only for MLLN

    invoice_value_check = case
                          when movement_within_state("MAHARASHTRA") then ci.invoice_value.to_f > 100000
                          else ci.invoice_value.to_f > 50000
                          end

    ci.eway_bill_number.present? || invoice_value_check
    #Eway bill is not required if invoice amount is less than defined above. Unless there is already eway bill entered
  end

  def check_mnm_ob_eway_bill_required(params)
    ci = params[:ci]
    @lr = ci.lr
    services = ["TRAILER-TRAILER", "Own Power-SURFACE", "Truck-Truck", "Convoy_Rail-TRAIN"]
    #services += ["FTL-Normal", "FTL-Premium", "FTL-Network", "FTL-Supply-Normal", "FTL-VehicleHire"] if @lr.shipper_id == 98594
    Rails.logger.info "MLLEwayBill: lr_id: #{ci.lr_id}, invoice_value: #{ci.invoice_value}. eway_bill_number: #{ci.eway_bill_number}"
    return false unless services.include?(ci.try(:lr).try(:provided_service_option).try(:name)) #Eway bill is required only for MLLN

    invoice_value_check = case
                          when movement_within_state("MAHARASHTRA") then ci.invoice_value.to_f > 100000
                          else ci.invoice_value.to_f > 50000
                          end

    ci.eway_bill_number.present? || invoice_value_check
    #Eway bill is not required if invoice amount is less than defined above. Unless there is already eway bill entered
  end

  def check_mnm_ib_eway_bill_required(params)
    ci = params[:ci]
    @lr = ci.lr
    #services += ["FTL-Normal", "FTL-Premium", "FTL-Network", "FTL-Supply-Normal", "FTL-VehicleHire"] if @lr.shipper_id == 98594
    services = ["FTL-Normal", "FTL-Premium"]
    Rails.logger.info "MLLEwayBill: lr_id: #{ci.lr_id}, invoice_value: #{ci.invoice_value}. eway_bill_number: #{ci.eway_bill_number}"
    return false unless services.include?(ci.try(:lr).try(:provided_service_option).try(:name)) #Eway bill is required only for MLLN

    invoice_value_check = case
                          when movement_within_state("MAHARASHTRA") then ci.invoice_value.to_f > 100000
                          else ci.invoice_value.to_f > 50000
                          end

    ci.eway_bill_number.present? || invoice_value_check
    #Eway bill is not required if invoice amount is less than defined above. Unless there is already eway bill entered
  end

  def movement_within_state(_state)
    @lr.consignor_state.try(:downcase) == _state.downcase && @lr.consignee_state.try(:downcase) == _state.downcase
  end
end


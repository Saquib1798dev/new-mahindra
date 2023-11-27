class LrDeliveryImport < BaseImport
  FIELDS = { 'service_provider_id'       => {title: 'BA', modifier: proc{|i,x,v| i.get_vendor_id(x, x)}, mandatory: true, primary: true},
             #'number'                   => {title: 'LRNumber', modifier: proc{|i,x,v| i.get_lr_number(x, v['service_provider_id'])}, mandatory: true, primary: true},
             'number'                    => {title: 'LRNumber', mandatory: true},
             'id'                        => {title: 'LRId', modifier: proc{|i,x,v| i.get_lr_id(v['number'], v['service_provider_id'])}, primary: true},
             #'state'                     => {title: 'State', modifier: proc{|i,x,v| "dispatched"}, primary: true},
             'delivered_with_exception'  => {title: 'Delivered with exception', modifier: proc{|i,x,v| i.delivered_with_exception?(x)}},
             'delivered_at'              => {title: 'Date and time', mandatory: true},
             'delivered_to_contact_name' => {title: 'Delivered To', mandatory: true},
             'delivery_notes'            => {title: 'Delivery Notes'},
             'is_payment_received'       => {title: 'COD Payment Received', line: true, submodel: 'cod_payment', modifier: proc{|i,x,v| i.cod_payment_received?(x)}},
             'payment_mode'              => {title: 'COD Payment Mode', line: true, submodel: 'cod_payment', modifier: proc{|i,x,v| i.cod_payment_mode(x)}},
             'system_payment_mode'       => {line: true, submodel: 'cod_payment', modifier: proc{|i,x,v| i.cod_system_payment_mode(v['payment_mode'])}},
             'ref1'                      => {title: 'COD Payment Ref1', line: true, submodel: 'cod_payment'},
             'ref1_name'                 => {title: 'COD Payment Ref1 Name', line: true, submodel: 'cod_payment'},
             'ref2'                      => {title: 'COD Payment Ref2', line: true, submodel: 'cod_payment'},
             'ref2_name'                 => {title: 'COD Payment Ref2 Name', line: true, submodel: 'cod_payment'},
             'attr_delivery_ref1'        => {title: 'Delivery Ref 1'},
             'attr_delivery_ref1_type'   => {title: 'Delivery Ref 1 Type'},
             'attr_delivery_ref2'        => {title: 'Delivery Ref 2'},
             'attr_delivery_ref2_type'   => {title: 'Delivery Ref 2 Type'},
             'current_user_id'           => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'delivery_reported_by'      => {modifier: proc{|i,x,v| "File Upload"}},
             'delivered_through'         => {modifier: proc{|i,x,v| "File Upload"}},
             'skip_late_delivery_reason' => {modifier: proc{|i,x,v| false}},
             'reason_for_delay_code_id'  => {title: 'Reason for delivery delay', modifier: proc{|i,x,v| i.delivery_reason_code_id(x)} },
             'attr_seal_intact'          => {title: 'Seal Intact', modifier: proc{|i,x,v| i.set_seal_intact(x)}},
             'attr_seal_mismatch'        => {title: 'Seal Mismatch', modifier: proc{|i,x,v| i.set_seal_status(x)}},
             'attr_actual_seal_number'   => {title: 'Actual Seal Number', type: :string}
           }

  CONFIG = { model:         TransportOrder, 
             type:          :transaction, 
             save_method:   :record_delivery,
             dbaction:      :update
           }

  def get_vendor_id(id_or_code, name)
    creator_company.present? && creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code), name, true)
  end

  def set_seal_status(value)
    value == true || ["true", "y", "yes"].include?(value.to_s.try(:downcase)) ? 'true' : 'false'
  end

  def set_seal_intact(value)
    value == false || ["false", "n", "no"].include?(value.to_s.try(:downcase)) ? 'false' : 'true'
  end

  #def get_lr_number(number, sp_id)
  #  get_lr(number, sp_id).try(:number).presence || number
  #end

  def get_lr_id(number, sp_id)
      get_lr(number, sp_id).try(:id)
  end

  def get_lr(number, sp_id)
    return nil unless number.present? && sp_id.present?
    s_number = TranstechHelper.sanitize_xlsx_str(number)
    lr = TransportOrder.where(number: s_number, service_provider_id: sp_id).uncanceled.all
    lr = TransportOrder.where(invoice_number: "Lr# " + s_number, service_provider_id: sp_id).uncanceled.all unless lr.size == 1
	  lr.size == 1 ? lr.first : nil
  end

  def delivered_with_exception?(value)
    return ["y", "true", "yes"].include?(sanitize_xlsx_str(value).to_s.downcase)
  end

  def cod_payment_received?(value)
    return ["y", "true", "yes"].include?(sanitize_xlsx_str(value).to_s.downcase)
  end

  def cod_payment_mode(name)
    return nil if name.blank?
    CategoryCode.payment_modes_for_cod_payment.detect{|cpm| cpm.downcase == name.to_s.strip.downcase}
  end

  def cod_system_payment_mode(payment_mode)
    return nil if payment_mode.blank?
    CodPayment.payment_mode_by_name('PaymentModeType', creator_company, payment_mode).try(:reference_1)
  end

  def delivery_reason_code_id(name)
    return nil if name.blank?
    CategoryCode.code_objects_for(REASON_FOR_DELAY, creator_company.try(:id)).detect{|cc| cc.name.upcase == name.upcase }.try(:id)
  end

  private

end

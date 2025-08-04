# == Schema Information
#
# Table name: invoices
#
#  id                         :integer          not null, primary key
#  number                     :string(40)
#  invoice_date               :datetime
#  due_date                   :datetime
#  submitted_at               :datetime
#  total_charge               :decimal(12, 3)
#  status                     :string(64)
#  customer_id                :integer
#  vendor_id                  :integer
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  customer_facility_id       :integer
#  vendor_facility_id         :integer
#  billing_cycle_code         :string(255)
#  invoice_group              :string(255)
#  invoice_facility_group     :string(255)
#  maker                      :string(255)      default("auto")
#  invoice_addressline_1      :string(255)
#  invoice_addressline_2      :string(255)
#  invoice_addressline_3      :string(255)
#  invoice_city               :string(50)
#  invoice_state              :string(50)
#  invoice_pincode            :string(8)
#  additional_notes_1         :string(255)
#  additional_notes_2         :string(255)
#  additional_notes_3         :string(255)
#  closing_notes              :text
#  publish_to_vendor          :boolean          default(FALSE)
#  publish_to_customer        :boolean          default(FALSE)
#  provided_service_option_id :integer
#  print_group                :string(255)
#  rejection_notes            :text
#
# Indexes
#
#  index_invoices_on_customer_id  (customer_id)
#  index_invoices_on_vendor_id    (vendor_id)
#

module InvoicesHelper
  def export_link(invoice, invoice_type, company)
    if invoice.holds.present?
      link_to(image_tag('export.png', :alt => 'Submit Invoice', :title => "Invoice is on Hold", :class => 'tipsy_tag'))
    elsif invoice.try(:submittable?) && !invoice.try(:revision_pending?)
      facebox_link_to(image_tag('export.png', :alt => 'Submit Invoice', :title => 'Submit Invoice', :class => 'tipsy_tag') , :url => submit_invoice_path(invoice, :type => invoice_type, :invoice_type => invoice.invoice_type), method: :get)
    elsif invoice.exported? && invoice.export_required?(company)
      link_to(image_tag('export.png', :alt => 'submit', :title => "Re-export Invoice", :class => 'tipsy_tag'), export_invoice_path(invoice, :type => invoice_type))
    end
  end
  def prepare_link(invoice, invoice_type)
    if invoice.present? && invoice.in_progress? && !invoice.is_equivalent_invoice?
      title = 'Prepare Invoice'
      html_params = {}
      html_params[:'data-confirm'] = 'Invoice date is in future. Do you want to proceed?' if invoice.invoice_date > Date.current
      link_to(image_tag('prepare.png', :alt => 'prepare', :title => title, :class => 'tipsy_tag'), prepare_invoice_path(invoice, :type => invoice_type), html_params)
    end
  end

  def approve_link(invoice, invoice_type, company)
    return unless company.try(:shipx_customer?)
    if invoice.present? && invoice.pending_approval?
      link_to(image_tag('approve.png', :alt => 'approve', :title => "Approve Invoice", :class => 'tipsy_tag'), approve_invoice_path(invoice, :type => invoice_type))
    end
  end

  def reject_link(invoice, invoice_type, company)
    return unless company.try(:shipx_customer?)
    if invoice.present? && invoice.pending_approval?
      facebox_link_to(image_tag('reject.png', :alt => 'reject', :title => "Reject Invoice", :class => 'tipsy_tag'), url: reject_form_invoice_path(invoice, type: invoice_type), method: :get)
    end
  end

  def generate_or_regenerate_inovice_number(invoice,id,type)
    return if invoice.is_equivalent_invoice?
    if type == "customer"
      title = invoice.number.present? ? 'Regenerate' : 'Generate'
      range = invoice.vendor.invoice_reference_range_list(NumericRange::RANGE_TYPE_INVOICE_REFERENCE, [invoice.vendor_address]).present?
    elsif type == "vendor"
      title = invoice.customer_ref_number.present? ? 'Regenerate' : 'Generate'
      range = invoice.shipper.invoice_reference_range_list(NumericRange::RANGE_TYPE_VENDOR_INVOICE_REFERENCE, [invoice.customer_address]).present?
    end
    status = invoice.status == Invoice::SUBMITTED || invoice.status == Invoice::CLOSED
    image_tag('icons-refresh.png', :alt => title, :title => title, :id => id, :class => 'tipsy_tag') if range && !status
  end

  def can_edit_invoice_date?(user, invoice, invoice_type)
    invoice.editable?
  end
  
  def other_title(invoice_type)
    invoice_type == CUSTOMER ? 'Customer' : 'Vendor'
  end

  def invoice_group_or_facility_name(invoice, invoice_type)
    invoice.invoice_group.presence || (invoice_type == CUSTOMER ? invoice.vendor_facility_name : invoice.customer_facility_name)
  end

  def other_facility_name(invoice, invoice_type)
    (invoice_type == CUSTOMER ? [invoice.customer_name, invoice.customer_facility_name] : [invoice.vendor_name, invoice.vendor_facility_name]).reject(&:blank?).join(': ')
  end

  def billing_cycle_name(billing_cycle_code)
    billing_cycle_code =~ /(\w+?)_/ && $1.humanize if billing_cycle_code.present?
  end

  def billing_period(billing_cycle_code)
    billing_cycle_code.sub(/\w+?_/, '').sub('_', ' to ') if billing_cycle_code.present?
  end

  def consignments_moveable?(invoice)
    return false if invoice.transport_orders.size == 1 && invoice.transport_orders.first.is_prepaid_or_to_pay_lr?
    invoice.transport_orders.size > 0  && invoice.editable?
  end

  def show_pending_invoice_action(transport_order)
    if transport_order.pending_invoice_action?
      image_tag("exclamation.png", :alt => 'Action Required',  :title  => 'Action Required', :class => 'tipsy_tag')
    else
      return safe_space
    end
  end

  def show_invoiced_charges_link(invoice, transport_order)
    ret = nil; 
    currency_code = currency_code(current_user)
    log_time_taken "show_invoiced_charges_link method" do 
    if @invoice_type != VENDOR
      edit_priv = case transport_order
                  when Lr then :edit_lr_charges
                  when Challan then :edit_challan_charges
                  when TripOrder then :edit_trip_charges
                  when SuppServiceOrderBill then :edit_service_order_charges
                  when AttachedVehicleOrder then :edit_vehicle_order_charges
                  else :edit_charges
                  end
    else
      edit_priv = case transport_order
                  when Lr then :edit_procurement_lr_charges
                  when Challan then :edit_procurement_challan_charges
                  when SuppServiceOrderBill then :edit_procurement_service_order_charges
                  when AttachedVehicleOrder then :edit_procurement_vehicle_order_charges
                  else :edit_procurement_charges
                  end
    end

    if transport_order.is_a?(SuppServiceOrderBill) && current_user.has_privilege?(:view_supplementary_service_orders)
      ret ||= link_to service_order_path(transport_order.supplementary_service_order) do
                content_tag(:span, "#{currency_code}", :class=> "WebRupee")+ " #{two_digit_precision(transport_order.total_charge, apply_for_negative=true)}"
              end
    elsif transport_order.is_a?(SuppServiceOrderBill)
      ret ||= content_tag(:span, "#{currency_code}", :class=> "WebRupee")+ " #{two_digit_precision(transport_order.total_charge, apply_for_negative=true)}"
    elsif has_privilege?(edit_priv) && invoice.editable?
      ret ||= link_to multi_edit_charges_path(chargeable_params(transport_order)) do
                content_tag(:span, "#{currency_code}", :class=> "WebRupee")+ " #{two_digit_precision(transport_order.total_charge)}"
              end
    elsif (allowed_to?(:view, :charges) && @invoice_type != VENDOR ) || allowed_to?(:view_charges, :challans)
      ret ||= link_to multi_show_charges_path(chargeable_params(transport_order)) do
                content_tag(:span, "#{currency_code}", :class=> "WebRupee")+ " #{two_digit_precision(transport_order.total_charge)}"
              end
    end
    end
    return ret
  end

  def allowed_to?(privilege, object_or_sym = nil) 
    @_allowed_to_hash ||= {}
    @_allowed_to_hash[privilege] ||= {}
    log_time_taken ("Allowed To?" ) do 
        @_allowed_to_hash[privilege][object_or_sym] = 
          permitted_to?(privilege, object_or_sym) unless @_allowed_to_hash[privilege].has_key? object_or_sym 
    end
    return @_allowed_to_hash[privilege][object_or_sym]
  end

  def can_edit_invoice_charge?
    (shipper? && has_privilege?(:edit_charges))  || (service_provider? && has_privilege?(:edit_procurement_charges))
  end

  def invoice_record_payment_link(invoice)
    if (@invoice_type == CUSTOMER && (has_privilege?(:manage_receipts) || has_privilege?(:record_receipts)))
      link_to image_tag('payment.png',:alt => "Record Receipt", :title => "Record Receipt", :class => 'tipsy_tag'), show_advance_paid_charges_path(chargeable_params(invoice).merge(:type => params[:type])), 'data-popup' => true 
    elsif (@invoice_type == VENDOR && (has_privilege?(:manage_payments) || has_privilege?(:record_payments)))
      link_to image_tag('payment.png',:alt => "Record Payment", :title => "Record Payment", :class => 'tipsy_tag'), show_advance_paid_charges_path(chargeable_params(invoice).merge(:type => params[:type])), 'data-popup' => true 

    end
  end

  def e_invoice_link(invoice, invoice_type)
    return if invoice.e_invoice_status == Invoice::NOT_REQUIRED
    if current_user.can_cancel_einvoice?(invoice) && invoice.e_invoice_status == Invoice::SUBMITTED && @invoice.e_invoice_cancel_expire_date.present? && @invoice.e_invoice_cancel_expire_date >= Time.now && (invoice&.transport_orders.any? { |manifest| manifest&.truck_category&.name&.casecmp('CONVOY')&.zero? })
      facebox_link_to(image_tag("eta.png", :alt => 'Cancel E-Invoice', :title => 'Cancel E-Invoice', :class => 'tipsy_tag'), url: cancel_e_invoice_invoice_path(invoice, :type => invoice_type), method: :get) if invoice.cancel_e_invoice_allowed?
    elsif current_user.can_post_einvoice?(invoice) && invoice.e_invoice_number.blank? && (invoice.e_invoice_status.blank? || invoice.e_invoice_status.in?([Invoice::REJECTED, Invoice::CANCELED])) && (invoice&.transport_orders.any? { |manifest| manifest&.truck_category&.name&.casecmp('CONVOY')&.zero? })
      link_to image_tag("eta.png", :alt => 'Post E-Invoice', :title => 'Post E-Invoice', :class => 'tipsy_tag'), post_e_invoice_invoice_path(invoice, :type => invoice_type)
    end
  end

  def can_see_options?(invoice,company)
    company.shipx_customer? || invoice.vendor_id == company.id
  end

  def can_request_revise?(company)
    company.can_request_revise_invoice? && !@invoice.is_equivalent_invoice?
  end

  def checking_contract(invoice)
    invoice.contract if invoice.present?
  end

  def internal_order_number_for(invoice)
    contract = checking_contract(invoice)
    return unless contract.present?
    if contract.group_data.present? && contract.original_shipper_group_id.present?
      group_data = JSON.parse(contract.group_data)
      shipper_id = invoice&.shipper&.id.to_s
      internal_order_id = group_data.values.find { |entry| entry["rowId"] == "row-#{shipper_id}" }&.dig("internalOrder")
      InternalOrder.find_by(id: internal_order_id)&.number
    elsif contract.internal_order.present?
      contract&.internal_order&.number
    end
  end

end

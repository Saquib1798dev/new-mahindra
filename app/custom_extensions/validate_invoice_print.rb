class ValidateInvoicePrint
  def validate(invoice)
    return unless invoice.customer.try(:revenue_provision_required?)
    if invoice.submitted? && invoice.number.blank? 
      {extn_can_print: false}
    end
  end
end

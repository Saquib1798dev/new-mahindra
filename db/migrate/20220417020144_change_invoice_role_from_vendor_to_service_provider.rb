class ChangeInvoiceRoleFromVendorToServiceProvider < ActiveRecord::Migration
  def up
    extension_points = ['fetch_custom_print_xml', 'invoice_request_revise',
                        'validate_invoice_on_submit', 'einvoice_extended_properties',
                        'invoice_extended_properties', 'additonal_ref_after_save']
    Extension.where(extension_point: extension_points).where(role: 'vendor').update_all(role: 'service_provider')
  end
end

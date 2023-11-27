class InvoicePodZipPrivilege < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'prepare_invoice_pods_zip', :description => 'Can Prepare Invoice PODs Zip', privilege_classification: 'Freight Billing')
  end

  def down
    CompanyPrivilege.find_by_name('prepare_invoice_pods_zip').try(:destroy)
  end
end

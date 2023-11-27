class AddPodZipToInvoiceEntityDocuments < ActiveRecord::Migration
  def change
    CategoryCode.create!(name: 'POD ZIP', category: "DocumentType", company_id: nil, reference_1: "Invoice") unless CategoryCode.where(name: 'POD ZIP', category: "DocumentType", reference_1: "Invoice").exists?
  end
end

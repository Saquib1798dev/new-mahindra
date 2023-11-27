class AddLrsZipDocumentTypeForCompany < ActiveRecord::Migration
  def up
    CategoryCode.create(name: "LRS ZIP",category: "DocumentType",reference_1: "Company") if CategoryCode.where(name: "LRS ZIP",category: "DocumentType",reference_1: "Company").blank?
  end

  def down
  end
end

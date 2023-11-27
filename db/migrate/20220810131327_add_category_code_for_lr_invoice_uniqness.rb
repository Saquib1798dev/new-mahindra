class AddCategoryCodeForLrInvoiceUniqness < ActiveRecord::Migration
  def up
    names = ["Shipper Financial year", "Consignor Facility Financial year"]
    names.each do |_name|
      CategoryCode.create(name: _name, category: "LrInvoiceNumberUniquenessBy") unless CategoryCode.where(name: _name, category: "LrInvoiceNumberUniquenessBy").present?
    end
  end

  def down
    names = ["Shipper Financial year", "Consignor Facility Financial year"]
    names.each do |_name|
      CategoryCode.where(name: _name, category: "LrInvoiceNumberUniquenessBy").map(&:delete) if CategoryCode.where(name: _name, category: "LrInvoiceNumberUniquenessBy").present?
    end
  end
end

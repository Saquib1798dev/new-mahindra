class AddUpiidToCategoryCode < ActiveRecord::Migration
  def self.up
    CategoryCode.create(name: 'UPI', category: 'System Payment Mode')
  end

  def self.down
    cct = CategoryCodeType.find_by_name('UPI')
    cct.destroy if cct.present?
  end
end

class InvoiceMinimumCharges < ActiveRecord::Migration
  def self.up
    create_table :invoice_minimum_charges do |t|
      t.integer   :vendor_id
      t.integer   :customer_id
      t.integer   :vendor_facility_id
      t.string    :charge_type, :null => false, :limit => 30
      t.float     :fixed_charge
      t.float     :minimum_charge
      t.userstamps
      t.timestamps
    end

    create_table :invoice_charge_line_items do |t|
      t.integer   :invoice_id
      t.string    :charge_type, :null => false, :limit => 30
      t.float     :additional_charge
      t.float     :tax_amount
      t.userstamps
      t.timestamps
    end

    add_column    :company_relationships,  :billing_cycle, :string, :limit => 24
    #backing up the existing data
    File.open("/tmp/invoice_cycle_backup_#{Time.now.strftime('%Y%m%d%H%M%S')}.out", 'w') do |f|
      Company.all.select(&:invoice_cycle?).map { |x| f.puts("#{x.id}:#{x.name}:#{x.invoice_cycle}") }
    end
    remove_column :companies, :invoice_cycle

    Invoice.find(:all, :conditions => ['status = ?', 'created']).map do |invoice|
      invoice.status = 'in_progress'
      invoice.save!
    end
  end

  def self.down

    Invoice.find(:all, :conditions => ['status = ?', 'in_progress']).map do |invoice|
      invoice.status = 'created'
      invoice.save!
    end
    add_column      :companies, :invoice_cycle, :string, :limit => 24
    remove_column   :company_relationships,  :billing_cycle
    drop_table      :invoice_charge_line_items
    drop_table      :invoice_minimum_charges
  end
end

class InvoiceChargeLineItem < ActiveRecord::Base
  # stampable
  belongs_to                :invoice
  validates_presence_of     :invoice_id, :charge_type, :additional_charge
  validates_numericality_of :additional_charge
  validates_numericality_of :tax_amount, :if => Proc.new { |x| x.tax_amount }
  before_save               :set_tax_amounts

  def charges_application_date 
    invoice.invoice_date
  end

  def service
    nil #TODO: we may need to map this to a static service
  end

  def tax_service
      service
  end

  def total_tax_amount
    tax_amount.to_f + cess1_amount.to_f + cess2_amount.to_f
  end

  private
  def set_tax_amounts
    self.tax_amount = ChargeHelperMethods.tax_amount_for(additional_charge, self , charge_type).to_f.round(2)
    if ChargeHelperMethods.tax_rate(self, charge_type) > 0.00
      self.cess1_name, self.cess1_rate = ChargeHelperMethods.cess1_details(service, charge_type, charges_application_date)
      self.cess1_amount = ChargeHelperMethods.cess1_amount_for(cl.total_charge, self, cl.description).to_f.round(2) if self.cess1_name.present?

      self.cess2_name, self.cess1_rate = ChargeHelperMethods.cess2_details(service, charge_type, charges_application_date)
      self.cess2_amount = ChargeHelperMethods.cess2_amount_for(cl.total_charge, self, cl.description).to_f.round(2) if self.cess2_name.present?
    end
  end


end

# == Schema Information
#
# Table name: invoice_charge_line_items
#
#  id                :integer          not null, primary key
#  invoice_id        :integer
#  charge_type       :string(30)       not null
#  additional_charge :decimal(12, 3)
#  tax_amount        :decimal(12, 3)
#  creator_id        :integer
#  updater_id        :integer
#  created_at        :datetime
#  updated_at        :datetime
#  cess1_name        :string(256)
#  cess1_amount      :decimal(12, 3)
#  cess2_name        :string(256)
#  cess2_amount      :decimal(12, 3)
#  cess1_rate        :float            default(0.0)
#  cess2_rate        :float            default(0.0)
#
# Indexes
#
#  index_invoice_charge_line_items_on_invoice_id  (invoice_id)
#

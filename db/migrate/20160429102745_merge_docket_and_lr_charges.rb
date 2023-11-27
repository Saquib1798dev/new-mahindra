class MergeDocketAndLrCharges < ActiveRecord::Migration
  def up
    RatingRule.where(charge_type: 'docket_charge').update_all(charge_type: 'lr_charge')
    ChargeLineItem.where(description: 'docket_charge').update_all(description: 'lr_charge')
    InvoiceMinimumCharge.where(charge_type: 'docket_charge').update_all(charge_type: 'lr_charge')
    InvoiceChargeLineItem.where(charge_type: 'docket_charge').update_all(charge_type: 'lr_charge')
  end
end

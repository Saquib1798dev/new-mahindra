class AddLedgerTypeCategoryCodeType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.where(category: CategoryCode::LEDGER_TYPE, reference_1_desc: "Type", reference_2_desc: "EntityType").last
    if !cct.present?
      cct = CategoryCodeType.create(category: CategoryCode::LEDGER_TYPE, reference_1_desc: "Type", reference_2_desc: "EntityType", managed_by_shipx_customer: false)
      CategoryCode.create(name: "Wallet", category: cct.category, reference_1: "Cash", reference_2: "Customer, Vendor, Driver")
      CategoryCode.create(name: "Short Term Credit", category: cct.category, reference_1: "Credit", reference_2: "Customer, Facility")
    end
  end

  def down
    cct = CategoryCodeType.where(category: CategoryCode::LEDGER_TYPE, reference_1_desc: "Type", reference_2_desc: "EntityType").last
    cc1 = CategoryCode.where(name: "Wallet", category: cct.category, reference_1: "Cash", reference_2: "Customer, Vendor, Driver").last
    cc2 = CategoryCode.where(name: "Short Term Credit", category: cct.category, reference_1: "Credit", reference_2: "Customer, Facility").last

    cc1.destroy if cc1.present?
    cc2.destroy if cc2.present?
    cct.destroy if cct.present?
  end
end

class AddCompanyPriviledgeCanConsolidateSplittedLrs < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'can_consolidate_split_lrs', description: 'Can Consolidate Split Lrs', privilege_classification: 'Consignments')
  end

  def down
    CompanyPrivilege.where(name: 'can_consolidate_split_lrs').map(&:destroy)
  end
end

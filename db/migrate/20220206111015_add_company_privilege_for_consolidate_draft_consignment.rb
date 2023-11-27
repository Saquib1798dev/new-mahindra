class AddCompanyPrivilegeForConsolidateDraftConsignment < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'can_consolidate_draft_lrs', description: 'Can Consolidate Draft Lrs', privilege_classification: 'Consignments')
  end

  def down
    CompanyPrivilege.where(name: 'can_consolidate_draft_lrs').map(&:destroy)
  end
end

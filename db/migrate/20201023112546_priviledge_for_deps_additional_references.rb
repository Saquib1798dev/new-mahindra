class PriviledgeForDepsAdditionalReferences < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage DepsIncident Additional References' , name: 'manage_deps_additional_ref', privilege_classification: 'DEPS')
  end

  def down
    CompanyPrivilege.where(name: 'manage_deps_additional_ref', privilege_classification: 'DepsIncident').map(&:destroy)
  end
end

class AddCompanyPrivilegeToBypassDateValidationOnLrCreation < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: 'bypass_date_validations_on_lr_create', description: 'Can bypass date validations on consignment create', privilege_classification: 'Consignments') unless CompanyPrivilege.find_by_name('bypass_date_validations_on_lr_create').present?
  end

  def down
  	CompanyPrivilege.where(name: 'bypass_date_validations_on_lr_create').map(&:destroy)
  end
end

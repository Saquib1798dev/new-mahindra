class AddManageLrContentAdditionalRefPrivilege < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage LR Content Additional Ref' , name: 'manage_lr_content_additional_ref', privilege_classification: 'Consignments') unless CompanyPrivilege.where(name: 'manage_lr_content_additional_ref').present?
  end

  def down
    CompanyPrivilege.where(name: 'manage_lr_content_additional_ref', privilege_classification: 'Consignments').map(&:destroy)
  end
end

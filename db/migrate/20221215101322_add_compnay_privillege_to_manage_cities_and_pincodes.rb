class AddCompnayPrivillegeToManageCitiesAndPincodes < ActiveRecord::Migration
  def up 
    cp = CompanyPrivilege.where(name: 'manage_cities_and_pincodes', description: 'Can manage cities and pincode', privilege_classification: 'Settings')
    CompanyPrivilege.create(name: 'manage_cities_and_pincodes', description: 'Can manage cities and pincode', privilege_classification: 'Settings') unless cp.present?
  end

  def down
    CompanyPrivilege.where(name: 'manage_cities_and_pincodes', description: 'Can manage cities and pincode', privilege_classification: 'Settings').try(:destroy)
  end

end
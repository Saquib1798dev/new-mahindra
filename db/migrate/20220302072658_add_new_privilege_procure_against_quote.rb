class AddNewPrivilegeProcureAgainstQuote < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'procure_against_quote', description: 'Procure gainst Quote', privilege_classification: "Pick up Request")
    CompanyPrivilege.create(name: 'procure_against_quote', description: 'Procure against Quote', privilege_classification: "Pick up Request") unless cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name: 'procure_against_quote', description: 'Procure gainst Quote', privilege_classification: "Pick up Request")
    cp&.destroy
  end
end

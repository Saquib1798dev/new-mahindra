class AddNewPriviledgeInvoicesStc < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'can_mark_as_short_term_credit', description: 'Can mark Invoice as Short Term Credit', privilege_classification: "Freight Billing")
    CompanyPrivilege.create(name: 'can_mark_as_short_term_credit', description: 'Can mark Invoice as Short Term Credit', privilege_classification: "Freight Billing") unless cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name: 'can_mark_as_short_term_credit', description: 'Can mark Invoice as Short Term Credit', privilege_classification: "Freight Billing").last
    cp&.destroy
  end

end

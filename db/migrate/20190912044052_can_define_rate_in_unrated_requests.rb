class CanDefineRateInUnratedRequests < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: 'define_rate_in_unrated_requests',
                            description: 'Can define rate in unrated requests',
                            privilege_classification: "Pick up Request")
  end

  def down
    CompanyPrivilege.find_by_name('define_rate_in_unrated_requests').try(:delete)
  end
end

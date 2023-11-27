class NonFocPrivilige < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'can_mark_rateable', :description => 'Can mark Non Rateable to Rateable', privilege_classification: 'Freight Billing')
  end

  def down
    CompanyPrivilege.find_by_name('can_mark_rateable').try(:destroy)
  end
end

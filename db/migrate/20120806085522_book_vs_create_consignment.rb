class BookVsCreateConsignment < ActiveRecord::Migration
  def self.up
    cp = CompanyPrivilege.create!(:name => 'book_consignment', :description => 'Can book consignment', 
                                                    :created_at => Time.now, :updated_at => Time.now) 
  end

  def self.down
    CompanyPrivilege.find_by_name('book_consignment').try(:destroy)
  end
end

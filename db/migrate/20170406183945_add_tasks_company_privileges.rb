class AddTasksCompanyPrivileges < ActiveRecord::Migration
  def self.up
  	["View Tasks","Start Task","Assign Task","Execute Task","Cancel Task","View Group Task"].each do |privileage|
  		CompanyPrivilege.create(name:privileage.gsub(" ","_").downcase,description:privileage,privilege_classification:"Tasks")
  	end
    HoldType::ENTITY_TYPE.each do |k,v|
      create_option = [{name:"add_#{v.downcase}_hold",description:"put #{k} on Hold",privilege_classification:"Holds"},
                      {name:"remove_#{v.downcase}_hold",description:"Remove #{k} from Hold",privilege_classification:"Holds"}]
      CompanyPrivilege.create(create_option)
    end
  end

  def self.down
    CompanyPrivilege.delete_all(privilege_classification:"Tasks")
    CompanyPrivilege.delete_all(privilege_classification:"Holds")
  end
end

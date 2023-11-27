class CreateCompanyGroup < ActiveRecord::Migration
  def up
  	create_table :company_groups do |t|
      t.string    :name
      t.string    :company_type
      t.integer   :holder_id
      t.string    :description
      t.userstamps
      t.timestamps
    end
  end

  def down
  	drop_table :company_groups
  end
end

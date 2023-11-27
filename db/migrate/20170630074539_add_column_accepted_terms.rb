class AddColumnAcceptedTerms < ActiveRecord::Migration
  def up
  	add_column :users, :accepted_term_at, :datetime
  	add_column :companies, :accepted_term_required, :boolean, :default => false
  	User.update_all(accepted_term_at: Time.current)
  end

  def down
  	remove_column :users, :accepted_term_at
  	remove_column :companies, :accepted_term_required
  end
end

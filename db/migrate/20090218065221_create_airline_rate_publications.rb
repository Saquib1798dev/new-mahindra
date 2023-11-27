class CreateAirlineRatePublications < ActiveRecord::Migration
  def self.up
    create_table :airline_rate_publications do |t|
      t.integer :airline_id
      t.datetime :validity_starts_at
      t.datetime :validity_ends_at

      t.userstamps
      t.timestamps
    end

    remove_column :airline_rates, :airline_id
    remove_column :airline_rates, :validity_starts_at
    remove_column :airline_rates, :validity_ends_at
    add_column :airline_rates, :airline_rate_publication_id, :integer
    add_index :airline_rates, :airline_rate_publication_id
  end

  def self.down
    remove_index :airline_rates, :airline_rate_publication_id
    remove_column :airline_rates, :airline_rate_publication_id
    add_column :airline_rates, :airline_id, :integer
    add_column :airline_rates, :validity_starts_at, :datetime
    add_column :airline_rates, :validity_ends_at, :datetime

    drop_table :airline_rate_publications
  end
end

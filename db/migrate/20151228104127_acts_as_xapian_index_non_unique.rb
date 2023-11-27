class ActsAsXapianIndexNonUnique < ActiveRecord::Migration
  def up
    remove_index "acts_as_xapian_jobs", name: "index_acts_as_xapian_jobs_on_model_and_model_id"
    add_index "acts_as_xapian_jobs", ["model", "model_id"], name: "index_acts_as_xapian_jobs_on_model_and_model_id"
  end

  def down
  end
end

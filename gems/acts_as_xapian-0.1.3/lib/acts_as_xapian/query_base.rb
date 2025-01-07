module ActsAsXapian
  # Base class for Search and Similar queries
  class QueryBase
    # Class-level constant for unlimited results
    UNLIMITED = 1_000_000

    attr_accessor :offset, :limit, :query, :query_models, :runtime, :cached_results

    def initialize
      @runtime = 0.0
    end

    # Return a description of the query
    def description
      query.description
    end

    # Returns the match set for the query with optional reload
    def matches(reload = false)
      return @matches unless @matches.nil? || reload

      begin
        @runtime += Benchmark.realtime do
          start_offset = @postpone_limit ? 0 : @offset
          results_limit = @postpone_limit ? UNLIMITED : @limit

          @matches = @index.enquire.mset(start_offset, results_limit, @check_at_least)
        end
        @matches
      rescue IOError => e
        if @retried.nil? && e.message.to_s =~ /DatabaseModifiedError/
          @retried = true
          @index.reset_enquire!
          initialize_enquire
          retry
        end
        raise
      end
    end

    # Fetch and process search results
    # def results_old_updated
    #   Rails.logger.info("------------------------- XXXXX--------- inside-results-saquib #{cached_results} ")
    #   return cached_results if cached_results.present?
    #   Rails.logger.info("------------------------- XXXXX--------- outside-result-saquib #{cached_results}")

    #   docs = nil
    #   @runtime += Benchmark.realtime do
    #     docs = matches.matches.map do |doc|
    #       {
    #         data: doc.document.data,
    #         percent: doc.percent,
    #         weight: doc.weight,
    #         collapse_count: doc.collapse_count
    #       }
    #     end
    #   end

    #   Rails.logger.debug("Xapian query (%.5fs) #{log_description}" % @runtime) if Rails.logger

    #   # Group ids by model
    #   lhash = docs.each_with_object({}) do |doc, s|
    #     model_name, id = doc[:data].split('-')
    #     (s[model_name] ||= []) << id
    #   end

    #   # Handle postponed limit if necessary
    #   if @postpone_limit
    #     process_postponed_limit!(docs, lhash)
    #   end

    #   # Fetch actual model instances
    #   chash = fetch_model_instances(lhash)

    #   # Attach models to documents
    #   docs.each do |doc|
    #     #here
    #     model_name, id = doc[:data].split('-')
    #     doc[:model] = chash[model_name][id.to_i]
    #   end

    #   @cached_results = docs
    # end

    # def results_old
    #   # If they've already pulled out the results, just return them.
    #   return self.cached_results unless self.cached_results.nil?

    #   docs = nil
    #   self.runtime += Benchmark::realtime do
    #     # Pull out all the results
    #     docs = self.matches.matches.map {|doc| {:data => doc.document.data, :percent => doc.percent, :weight => doc.weight, :collapse_count => doc.collapse_count} }
    #   end

    #   # Log time taken, excluding database lookups below which will be displayed separately by ActiveRecord
    #   ActiveRecord::Base.logger.debug("  Xapian query (%.5fs) #{self.log_description.gsub('%','%%')}" % self.runtime) if ActiveRecord::Base.logger

    #   # Group the ids by the model they belong to
    #   lhash = docs.inject({}) do |s,doc|
    #     model_name, id = doc[:data].split('-')
    #     (s[model_name] ||= []) << id
    #     s
    #   end

    #   if @postpone_limit
    #     found = lhash.map do |(class_name, ids)|
    #       model = class_name.constantize # constantize is expensive do once
    #       Rails.logger.info("before with_xapian_scope-------------------primary key----")
    #       model.with_xapian_scope(ids) { model.find(:all, @find_options.merge(:select => "#{model.table_name}.#{model.primary_key}")) }.map {|m| m.xapian_document_term }
    #     end.flatten

    #     self.runtime += Benchmark::realtime do
    #       found = found.inject({}) {|s,i| s[i] = true; s } # hash key searching is MUCH faster than an array sequential scan
    #       docs.delete_if {|doc| !found.delete(doc[:data]) }

    #       @matches_estimated = docs.size

    #       docs = docs[@offset,@limit] || []

    #       lhash = docs.inject({}) do |s,doc|
    #         model_name, id = doc[:data].split('-')
    #         (s[model_name] ||= []) << id
    #         s
    #       end
    #     end
    #   end

    #   # for each class, look up the associated ids
    #   chash = lhash.inject({}) do |out, (class_name, ids)|
    #     model = class_name.constantize # constantize is expensive do once
    #     Rails.logger.info("before found-------------------#{model}----")
    #     found = model.with_xapian_scope(ids) do |records|
    #       Rails.logger.debug("Query before @find_options: #{records.to_sql}")
    #       records = records.where(@find_options)
    #       Rails.logger.debug("Query after @find_options: #{records.to_sql}")
    #       records
    #     end
    #     Rails.logger.info("Found #{found} records for model #{model}   #{found} 000000000000000000")
    #     Rails.logger.info("after found-------------------#{found}----")
    #     out[class_name] = found.inject({}) {|s,f| s[f.id] = f; s }
    #     Rails.logger.info("after out-------------------#{out}----")
    #     out
    #   end

    #   # add the model to each doc
    #   docs.each do |doc|
    #     model_name, id = doc[:data].split('-')
    #     doc[:model] = chash[model_name][id.to_i]
    #   end

    #   self.cached_results = docs
    # end

    def results
      # If they've already pulled out the results, just return them.
      return self.cached_results unless self.cached_results.nil?
    
      docs = nil
      self.runtime += Benchmark::realtime do
        # Pull out all the results
        docs = self.matches.matches.map do |doc| 
          { 
            :data => doc.document.data, 
            :percent => doc.percent, 
            :weight => doc.weight, 
            :collapse_count => doc.collapse_count 
          }
        end
      end
    
      # Log time taken, excluding database lookups below which will be displayed separately by ActiveRecord
      ActiveRecord::Base.logger.debug("  Xapian query (%.5fs) #{self.log_description.gsub('%','%%')}" % self.runtime) if ActiveRecord::Base.logger
    
      # Group the ids by the model they belong to
      lhash = docs.inject({}) do |s, doc|
        model_name, id = doc[:data].split('-')
        (s[model_name] ||= []) << id
        s
      end
    
      if @postpone_limit
        found = lhash.map do |(class_name, ids)|
          model = class_name.constantize # constantize is expensive, so do it once
          Rails.logger.info("before with_xapian_scope-------------------primary key----")
          
          # Fetch the records from the model with xapian_scope and return the full objects
          model.with_xapian_scope(ids) do 
            model.find(:all, @find_options.merge(:select => "#{model.table_name}.#{model.primary_key}"))
          end
        end.flatten
    
        self.runtime += Benchmark::realtime do
          # Create a hash where each key is the model object ID and the value is the object itself

          found = found.inject({}) do |s, m|
            s[m.id] = m
            s
          end

          Rails.logger.info("after found with_xapian_scope----#{found}---------------primary key----")
    
          # Filter docs based on found objects (using their IDs)
          docs.delete_if { |doc| !found.delete(doc[:data].split('-')[1].to_i) }
    
          @matches_estimated = docs.size
    
          docs = docs[@offset, @limit] || []
    
          lhash = docs.inject({}) do |s, doc|
            model_name, id = doc[:data].split('-')
            (s[model_name] ||= []) << id
            s
          end
        end
      end
    
      # for each class, look up the associated ids
      chash = lhash.inject({}) do |out, (class_name, ids)|
        model = class_name.constantize # constantize is expensive, so do it once
        Rails.logger.info("before found-------------------#{model}----")
        
        found = model.with_xapian_scope(ids) do |records|
          Rails.logger.debug("Query before @find_options: #{records.to_sql}")
          records = records.where(@find_options)
          Rails.logger.debug("Query after @find_options: #{records.to_sql}")
          records
        end
        Rails.logger.info("Found #{found} records for model #{model}   #{found} 000000000000000000")
        
        Rails.logger.info("after found-------------------#{found}----")
        # Add the found objects to the hash using their IDs
        if found.is_a?(Array)
          found = found.inject({}) do |s, m|
            s[m.id] = m
            s
          end
        else
          # Handle the case where found is not an array
          found = {}
        end
        Rails.logger.info("after out-------------------#{out}----")
        out
      end
    
      # Add the model to each doc
      docs.each do |doc|
        model_name, id = doc[:data].split('-')
        # Ensure that chash[model_name] is not nil
        if chash[model_name] && chash[model_name][id.to_i]
          doc[:model] = chash[model_name][id.to_i]
        else
          # Handle cases where the model is not found (e.g., set doc[:model] to nil or log the error)
          doc[:model] = nil
        end
      end
    
      # Cache the results
      self.cached_results = docs
    end
    

    protected

    # Initialize database for given models
    def initialize_db(models)
      @runtime = 0.0
      @index = ReadableIndex.index_for(models)
      raise "ActsAsXapian::ReadableIndex not initialized" if @index.nil?
    end

    # Initialize query with given options
    def initialize_query(options)
      @runtime += Benchmark.realtime do
        @offset = options[:offset].to_i
        @limit = (options[:limit] || UNLIMITED).to_i
        @check_at_least = (options[:check_at_least] || 100).to_i
        @sort_by_prefix = options[:sort_by_prefix]
        @sort_by_ascending = options.fetch(:sort_by_ascending, true)
        @collapse_by_prefix = options[:collapse_by_prefix]
        @find_options = options[:find_options] || {}
        @postpone_limit = !(@find_options.blank? ||
                            (@find_options[:conditions].blank? &&
                             @find_options[:joins].blank?))

        @cached_results = nil
      end

      initialize_enquire
    end

    # Initialize Xapian enquire with sorting and collapsing
    def initialize_enquire
      @runtime += Benchmark.realtime do
        @index.enquire.query = query

        if @sort_by_prefix.nil?
          @index.enquire.sort_by_relevance!
        else
          value = @index.values_by_prefix[@sort_by_prefix]
          raise "couldn't find prefix '#{@sort_by_prefix}'" if value.nil?

          @index.enquire.sort_by_value_then_relevance!(value, !@sort_by_ascending)
        end

        if @collapse_by_prefix.nil?
          @index.enquire.collapse_key = Xapian.BAD_VALUENO
        else
          value = @index.values_by_prefix[@collapse_by_prefix]
          raise "couldn't find prefix '#{@collapse_by_prefix}'" if value.nil?
          @index.enquire.collapse_key = value
        end
      end
    end

    private

    # Process postponed limit
    def process_postponed_limit!(docs, lhash)
      found = lhash.flat_map do |class_name, ids|
        model = class_name.constantize
        model.with_xapian_scope(ids) do
          model.where(@find_options.merge(select: "#{model.table_name}.#{model.primary_key}"))
               .map(&:xapian_document_term)
        end
      end

      @runtime += Benchmark.realtime do
        found_hash = found.each_with_object({}) { |i, s| s[i] = true }
        docs.delete_if { |doc| !found_hash.delete(doc[:data]) }

        @matches_estimated = docs.size
        docs.slice!(@offset, @limit)

        lhash = docs.each_with_object({}) do |doc, s|
          model_name, id = doc[:data].split('-')
          (s[model_name] ||= []) << id
        end
      end

      lhash
    end

    # Fetch model instances for given ids
    def fetch_model_instances(lhash)
      return {} unless lhash.is_a?(Hash)

      lhash.each_with_object({}) do |(class_name, ids), out|
        begin
          model = class_name.constantize
          found = model.with_xapian_scope(ids) do |records|
            Rails.logger.debug("Query before @find_options: #{records.to_sql}")
            records = records.where(@find_options)
            Rails.logger.debug("Query after @find_options: #{records.to_sql}")
            records
          end

          if found.present?
            loaded_records = found.limit(10).to_a
            out[class_name] = loaded_records.index_by(&:id)
          else
            out[class_name] = {}
          end
        rescue => e
          Rails.logger.error("Error processing #{class_name}: #{e.message}")
        end
      end
    end
  end
end

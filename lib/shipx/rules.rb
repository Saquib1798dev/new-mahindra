module ShipX
  module Rules
    class RuleSet
      def initialize(&b)
        @rules = {}
        instance_eval(&b)
      end

      def add(rule)
        if @rules[rule.name].nil?
          @rules[rule.name] = rule
        end
      end

      def assert_on_all_matching_rules(*fact)
        acted = false
        matching_rules(*fact).each do |name,rule|
          rule.execute(*fact)
          acted = true
        end
        return acted
      end

      def assert(*fact)
        name, rule = matching_rules(*fact).first
        rule.present? && rule.execute(*fact) ? true : false
      end

      def matching_rules(*fact)
        @rules.select { |name, rule| rule.assert(*fact)  }
      end

      def rule(name, &ruleb)
        self.add(Rule.new(self,name,&ruleb))
      end
    end

    class OrderedRuleSet < RuleSet
      attr_accessor :rules
      def initialize(&b)
        @rules = []
        instance_eval(&b)
      end

      def add(rule)
        @rules.push rule
      end

      def assert_on_all_matching_rules(*fact)
        acted = false
        matching_rules(*fact).each do |rule|
          rule.execute(*fact)
          acted = true
        end
        return acted
      end

      def assert(*fact)
        rule = matching_rules(*fact).first
        rule.present? && rule.execute(*fact) ? true : false
      end

      def matching_rules(*fact)
        @rules.select { |rule| rule.assert(*fact)  }
      end

    end

    private

    class Rule
      attr_accessor :ruleset, :name , :block, :conditions, :actions,:block

      def initialize(ruleset, name, &block)
        self.ruleset = ruleset
        self.name = name
        self.conditions = []
        self.actions = []
        instance_eval(&block)
      end

      def condition(&b)
        self.add_condition(&b)
      end

      def action(&a)
        self.add_action(&a)
      end

      def assert(*fact)
        ret = true
        conditions.each do |condition|
          ret = condition.call(*fact)
          break unless ret
        end
        return ret
      end

      def execute(*fact)
        actions.each do |action|
          action.call(*fact)
        end
      end

      def add_condition(&b)
        self.conditions << b
      end

      def add_action (&a)
        self.actions << a
      end
    end
  end
end

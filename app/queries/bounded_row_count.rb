# frozen_string_literal: true

# Counts the rows of a relation without ever reading more than `limit` of them,
# for numbers shown to a person ("about 61,400 events") on tables too large to
# count in a page request.
#
# Up to `limit` rows the count is exact: the query counts a subquery that stops
# at `limit + 1` rows, so its cost is bounded by `limit` however large the
# table is. Past the limit the count is PostgreSQL's own row estimate for the
# same relation, read from EXPLAIN without running the query. That costs the
# same on any table size and is as good as the table's statistics, so it is
# rounded to two significant digits and reported as approximate. It is never
# reported below the limit, because that many rows were seen.
class BoundedRowCount
  DEFAULT_LIMIT = 100_000
  ESTIMATE_SIGNIFICANT_DIGITS = 2

  Result = Data.define(:count, :exact) do
    alias_method :to_i, :count

    def exact?
      exact
    end

    def approximate?
      !exact
    end

    def zero?
      count.zero?
    end

    # Adds two counts; the sum is exact only when both parts are.
    def +(other)
      self.class.new(count: count + other.count, exact: exact && other.exact)
    end
  end

  def self.call(relation, limit: DEFAULT_LIMIT)
    new(relation, limit: limit).call
  end

  def self.exact(count)
    Result.new(count: count, exact: true)
  end

  def initialize(relation, limit: DEFAULT_LIMIT)
    @relation = relation.except(:order, :limit, :offset)
    @limit = Integer(limit)
    raise ArgumentError, "limit must be positive" unless @limit.positive?
  end

  def call
    counted = relation.limit(limit + 1).count
    return Result.new(count: counted, exact: true) if counted <= limit

    Result.new(count: [ rounded(planner_estimate), limit ].max, exact: false)
  end

  private

  attr_reader :relation, :limit

  def planner_estimate
    plan = relation.klass.with_connection do |connection|
      connection.select_value("EXPLAIN (FORMAT JSON) #{relation.to_sql}")
    end
    plan = JSON.parse(plan) if plan.is_a?(String)
    plan.dig(0, "Plan", "Plan Rows").to_f.round
  end

  def rounded(rows)
    digits = rows.to_s.length
    return rows if digits <= ESTIMATE_SIGNIFICANT_DIGITS

    magnitude = 10**(digits - ESTIMATE_SIGNIFICANT_DIGITS)
    (rows.to_f / magnitude).round * magnitude
  end
end

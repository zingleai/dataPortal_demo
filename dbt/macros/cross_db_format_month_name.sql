{% macro cross_db_format_month_name(date_col) %}
    {#- Cross-engine full month name formatting.
        Snowflake : to_char(date_col, 'MMMM')       → 'January'
        DuckDB    : strftime(date_col, '%B')         → 'January'
        StarRocks : date_format(date_col, '%M')      → 'January' -#}
    {%- set engine = get_compute() -%}
    {%- if engine == 'snowflake' -%}
        to_char({{ date_col }}, 'MMMM')
    {%- elif engine == 'duckdb' -%}
        strftime({{ date_col }}, '%B')
    {%- elif engine == 'starrocks' -%}
        date_format({{ date_col }}, '%M')
    {%- else -%}
        to_char({{ date_col }}, 'MMMM')
    {%- endif -%}
{% endmacro %}

{% macro cross_db_date_diff(datepart, start_date, end_date) %}
    {#- Cross-engine date difference.
        Snowflake : datediff('day', start, end)
        DuckDB    : date_diff('day', start, end)
        StarRocks : timestampdiff(DAY, start, end) -#}
    {%- set engine = get_compute() -%}
    {%- if engine == 'snowflake' -%}
        datediff('{{ datepart }}', {{ start_date }}, {{ end_date }})
    {%- elif engine == 'duckdb' -%}
        date_diff('{{ datepart }}', {{ start_date }}, {{ end_date }})
    {%- elif engine == 'starrocks' -%}
        timestampdiff({{ datepart }}, {{ start_date }}, {{ end_date }})
    {%- else -%}
        datediff('{{ datepart }}', {{ start_date }}, {{ end_date }})
    {%- endif -%}
{% endmacro %}

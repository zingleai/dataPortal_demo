{% macro get_compute() %}
    {#- Extracts the compute engine from model tags (e.g. "compute:duckdb" → "duckdb").
        Falls back to "snowflake" when no compute tag is present. -#}
    {%- set model_tags = config.get('tags', []) -%}
    {%- for tag in model_tags -%}
        {%- if tag.startswith('compute:') -%}
            {{ return(tag[8:]) }}
        {%- endif -%}
    {%- endfor -%}
    {{ return('snowflake') }}
{% endmacro %}

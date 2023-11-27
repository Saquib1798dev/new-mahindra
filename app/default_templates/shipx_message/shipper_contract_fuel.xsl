<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text" />
<xsl:template match="/eventable">
Hello,

Fuel price change alert for <xsl:value-of select="contract-name"/>.

Fuel price change is impacting following contract:
Contract Name : <xsl:value-of select="contract-name"/>
Customer 			: <xsl:value-of select="customer-name"/>
Service 			: <xsl:value-of select="service-name"/>
Contract Date : <xsl:value-of select="start-date"/> to <xsl:value-of select="end-date"/>

For more details on the contract, please check contract online.
--
</xsl:template>
</xsl:stylesheet>
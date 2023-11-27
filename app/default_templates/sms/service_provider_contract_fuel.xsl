<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text" />
<xsl:template match="/eventable">
Fuel price change alert for <xsl:value-of select="contract-name"/>.
</xsl:template>
</xsl:stylesheet>
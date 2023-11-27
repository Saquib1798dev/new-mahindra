<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Trip# <xsl:value-of select="number"/> dispatched from <xsl:value-of select="dispatch-facility-name"/> on <xsl:value-of select="dispatch-date"/>
</xsl:template>
</xsl:stylesheet>

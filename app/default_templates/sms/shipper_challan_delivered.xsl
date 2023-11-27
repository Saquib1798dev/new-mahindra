<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Challan# <xsl:value-of select="number"/> delivered to: <xsl:value-of select="delivered-to-contact-name"/> at <xsl:value-of select="delivered-at-location"/>
<xsl:choose>
<xsl:when test="delivered-without-damage-and-shortage = 'true'">
without exception
</xsl:when>
<xsl:otherwise>
with exception
</xsl:otherwise>
</xsl:choose>
</xsl:template>


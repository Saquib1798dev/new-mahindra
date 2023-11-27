<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Consignment <xsl:value-of select="number"/> is <xsl:value-of select="event-description"/>

</xsl:template>
</xsl:stylesheet>
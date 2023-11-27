<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">
Customer <xsl:value-of select="name"/> is released from hold.
</xsl:template>
</xsl:stylesheet>

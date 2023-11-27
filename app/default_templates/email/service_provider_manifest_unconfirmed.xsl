<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Trip# <xsl:value-of select="number"/> has been Un-Confirmed.

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
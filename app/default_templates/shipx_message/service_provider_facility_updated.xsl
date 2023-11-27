<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Customer Facility# <xsl:value-of select="name"/> for <xsl:value-of select="company-name"/> has been updated.

--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
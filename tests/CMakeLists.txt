find_program(QMLTESTRUNNER qmltestrunner HINTS ${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS} REQUIRED)

add_test(NAME reminder_notifications
    COMMAND ${QMLTESTRUNNER} -import ${CMAKE_CURRENT_SOURCE_DIR}/imports
        -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_remindernotifications.qml)
set_tests_properties(reminder_notifications PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)

add_test(NAME ring_timeout
    COMMAND ${QMLTESTRUNNER} -input ${CMAKE_CURRENT_SOURCE_DIR}/tst_ringtimeout.qml)
set_tests_properties(ring_timeout PROPERTIES ENVIRONMENT QT_QPA_PLATFORM=offscreen)

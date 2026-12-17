import React from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { useDispatch, useSelector } from 'react-redux';

import { IReduxState, IStore } from '../../../app/types';
import { hideSheet } from '../../../base/dialog/actions';
import BottomSheet from '../../../base/dialog/components/native/BottomSheet';
import BaseTheme from '../../../base/ui/components/BaseTheme.native';
import { selectCameraSource } from '../../../mobile/meliora-camera/actions';
import { CameraSource } from '../../../mobile/meliora-camera/reducer';

const labels: Record<CameraSource, string> = {
    front: 'Front iPhone camera',
    rear: 'Rear iPhone camera',
    bfl: 'BFL camera (prepare if needed)',
    unknown: 'Unknown',
    unavailable: 'Unavailable'
};

const styles = StyleSheet.create({
    content: { padding: 16 },
    heading: { color: BaseTheme.palette.text01, fontSize: 17, fontWeight: '600', marginBottom: 8 },
    option: { paddingVertical: 12 },
    optionText: { color: BaseTheme.palette.text01, fontSize: 16 }
});

interface IOptionProps {
    active: CameraSource;
    pending: boolean;
    source: CameraSource;
}

// Keep this small option beside its experimental sheet.
// eslint-disable-next-line react/no-multi-comp
function CameraOption({ active, pending, source }: IOptionProps): JSX.Element {
    const dispatch = useDispatch<IStore['dispatch']>();
    const onPress = () => {
        dispatch(hideSheet());
        dispatch(selectCameraSource(source));
    };

    return (
        <Pressable
            accessibilityLabel = { labels[source] }
            accessibilityRole = 'button'
            disabled = { pending || source === active }
            // eslint-disable-next-line react/jsx-no-bind
            onPress = { onPress }
            style = { styles.option }>
            <Text style = { styles.optionText }>
                { source === active ? '✓ ' : '' }{ labels[source] }
            </Text>
        </Pressable>
    );
}

/**
 * This sheet is used only when at least three sources are offered.
 *
 * @returns {JSX.Element} The camera choices in the existing Jitsi bottom sheet.
 */
// eslint-disable-next-line react/no-multi-comp
export default function MeliOraCameraSourceMenu(): JSX.Element {
    const camera = useSelector((state: IReduxState) => state['features/mobile/meliora-camera']);

    return (
        <BottomSheet>
            <View style = { styles.content }>
                <Text style = { styles.heading }>
                    Select camera
                </Text>
                { camera.offered.map((source: CameraSource) => (
                    <CameraOption
                        active = { camera.active }
                        key = { source }
                        pending = { camera.pending }
                        source = { source } />
                )) }
            </View>
        </BottomSheet>
    );
}
